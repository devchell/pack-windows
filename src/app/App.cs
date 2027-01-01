// Janela do Pack Windows: navegação, tema e as chamadas ao PowerShell.
using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Markup;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Threading;
using Microsoft.Win32;

[assembly: AssemblyTitle("Pack Windows")]
[assembly: AssemblyProduct("Pack Windows")]
[assembly: AssemblyVersion("1.2.0.0")]
[assembly: AssemblyFileVersion("1.2.0.0")]

static partial class Programa
{
    static readonly string[][] Menu = {
        new[] { "inicio", "Início", "house" },
        new[] { "meupc", "Meu PC", "display" },
        new[] { "restauracao", "Restauração", "clock-rotate-left" },
        new[] { "diagnostico", "Diagnóstico", "stethoscope" },
        new[] { "reparo", "Reparo", "wrench" },
        new[] { "limpeza", "Limpeza", "broom" },
        new[] { "seguranca", "Segurança", "shield-halved" },
        new[] { "rede", "Rede", "network-wired" },
        new[] { "processos", "Processos e boot", "rocket" },
        new[] { "fps", "FPS", "gauge-high" },
        new[] { "debloat", "Debloat", "box-open" },
    };

    static Window janela;
    static StackPanel nav, temas, pagina;
    static TextBlock titulo, sub;
    static Motor motor;
    static Dictionary<string, object> dados;
    static string atual = "inicio";
    static bool escuro;
    static string modo = "sistema";
    static bool recolhida;
    static bool telaCheia;
    static Rect antesDaTelaCheia;
    static string telaMostrada = "";    // última tela que já fez a entrada
    static int posMostrada;
    static string ocupado;              // null quando nada está rodando
    static string aviso = "";           // resultado da última ação
    static DispatcherTimer relogio;
    static Mutex unico;                 // fechado antes de abrir a versão nova

    [STAThread]
    static void Main(string[] args)
    {
        bool primeiro;
        CarregarIdioma();
        using (unico = new Mutex(true, @"Global\PackWindows", out primeiro))
        {
            if (!primeiro)
            {
                MessageBox.Show(Idioma.Tr("O Pack Windows já está aberto."), "Pack Windows");
                return;
            }
            Registro.Iniciar();
            Atualizacao.LimparAntigo(Assembly.GetExecutingAssembly().Location);
            using (motor = new Motor())
                Abrir(args);
            Registro.Programa("Pack Windows fechado.");
        }
    }

    static void CarregarIdioma()
    {
        using (var leitor = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream("idioma-en.txt")))
            Idioma.Carregar(leitor.ReadToEnd());
        Idioma.Ingles = Ler("idioma.txt") == "en";
    }

    static void EscolherIdioma(bool ingles)
    {
        if (Idioma.Ingles == ingles) return;
        Idioma.Ingles = ingles;
        Gravar("idioma.txt", ingles ? "en" : "pt");
        TextosFixos();
        AtualizarEfeitos();
        AjustarBarra(false);
        Mostrar();
    }

    // Os textos que vêm prontos no App.xaml. Partem sempre do português, para dar para voltar.
    static void TextosFixos()
    {
        ((TextBlock)janela.FindName("RotuloRecolher")).Text = Idioma.Tr("Recolher menu");
        foreach (var nome in new[] { "Minimizar", "Fechar" })
        {
            var b = (Button)janela.FindName(nome);
            b.ToolTip = Idioma.Tr(nome);
            System.Windows.Automation.AutomationProperties.SetName(b, Idioma.Tr(nome));
        }
        RotularTelaCheia();
    }

    static void Abrir(string[] args)
    {
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("App.xaml"))
            janela = (Window)XamlReader.Load(s);
        nav = (StackPanel)janela.FindName("Nav");
        temas = (StackPanel)janela.FindName("Temas");
        pagina = (StackPanel)janela.FindName("Pagina");
        titulo = (TextBlock)janela.FindName("Titulo");
        sub = (TextBlock)janela.FindName("Sub");

        var tela = SystemParameters.WorkArea;
        janela.Width = Math.Min(janela.Width, tela.Width);
        janela.Height = Math.Min(janela.Height, tela.Height);

        var logo = (Canvas)janela.FindName("Logo");
        foreach (var parte in Icones.Logo)
            logo.Children.Add(new System.Windows.Shapes.Path { Data = Geometry.Parse(parte[1]), Fill = Cor(parte[0]) });

        // --pagina e --escuro/--claro servem para conferir as telas.
        modo = ModoSalvo();
        recolhida = Ler("barra.txt") == "recolhida";
        bool cheia = false;
        string salvos = Ler("efeitos.txt");
        if (Array.IndexOf(Escolhas, salvos) >= 0) efeitos = salvos;
        for (int i = 0; i < args.Length; i++)
        {
            if (args[i] == "--escuro") modo = "escuro";
            if (args[i] == "--claro") modo = "claro";
            if (args[i] == "--recolhida") recolhida = true;
            if (args[i] == "--idioma" && i + 1 < args.Length) Idioma.Ingles = args[i + 1] == "en";
            if (args[i] == "--telacheia") cheia = true;
            if (args[i] == "--efeitos" && i + 1 < args.Length && Array.IndexOf(Escolhas, args[i + 1]) >= 0) efeitos = args[i + 1];
            if (args[i] == "--pagina" && i + 1 < args.Length) foreach (var m in Menu) if (m[0] == args[i + 1]) atual = m[0];
            if (args[i] == "--pagina" && i + 1 < args.Length && args[i + 1] == "config") atual = "config";
        }
        escuro = Escuro();
        Tema();
        SystemEvents.UserPreferenceChanged += SistemaMudou;
        janela.Closed += (o, e) => SystemEvents.UserPreferenceChanged -= SistemaMudou;

        ((Button)janela.FindName("Minimizar")).Click += (o, e) => Minimizar();
        ((Button)janela.FindName("Fechar")).Click += (o, e) => janela.Close();
        MouseButtonEventHandler arrastar = (o, e) => { if (!telaCheia && e.ButtonState == MouseButtonState.Pressed) janela.DragMove(); };
        ((Border)janela.FindName("Topo")).MouseLeftButtonDown += arrastar;
        ((Grid)janela.FindName("Barra")).MouseLeftButtonDown += arrastar;

        ((Button)janela.FindName("Recolher")).Click += (o, e) => Recolher();
        ((Button)janela.FindName("TelaCheia")).Click += (o, e) => TelaCheia();
        janela.PreviewKeyDown += (o, e) =>
        {
            if (e.Key == Key.F11 || (e.Key == Key.Escape && telaCheia)) { TelaCheia(); e.Handled = true; }
        };
        janela.SizeChanged += (o, e) => Ajustar();
        TextosFixos();
        AjustarBarra(false);
        AnimarBotoes();
        PrepararJanela();
        janela.Closing += (o, e) =>
        {
            if (ocupado == "ponto")
            {
                e.Cancel = true;
                MessageBox.Show(janela, Idioma.Tr("O Windows ainda está criando o ponto. Espere terminar para fechar."), "Pack Windows");
            }
            else if (TarefaRodando() && !Confirmar("Tem uma tarefa mexendo no Windows. Fechar agora pode deixar o serviço pela metade. Fechar mesmo assim?")) e.Cancel = true;
            if (!e.Cancel) EncerrarSessoes();
        };
        janela.ContentRendered += (o, e) =>
        {
            if (cheia) TelaCheia();
            var caixa = (Viewbox)janela.FindName("LogoCaixa");
            if (Completo)
            {
                var g = Grupo(caixa);
                var salto = Passos(700, 0.4, 1.15, 0.96, 1);
                ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleXProperty, salto);
                ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleYProperty, salto);
                ((RotateTransform)g.Children[1]).BeginAnimation(RotateTransform.AngleProperty, Passos(700, -40, 8, 0));
            }
            Iniciar();
            ProcurarVersao();
        };

        Mostrar();
        new Application().Run(janela);
    }

    static void Iniciar()
    {
        Rodar("cache", () => motor.Cache(), r =>
        {
            dados = (Dictionary<string, object>)r;
            if (dados == null) Analisar();
        });
    }

    static void Analisar()
    {
        Rodar("analise", () => motor.Analisar(), r => dados = (Dictionary<string, object>)r);
    }

    static void CriarPonto(bool podeLigar)
    {
        if (ocupado != null) return;
        if (!podeLigar && !Confirmar("Criar um ponto de restauração agora? Costuma levar menos de 2 minutos.")) return;
        aviso = "";
        Rodar("ponto", () => motor.CriarPonto(podeLigar), r =>
        {
            var res = (Dictionary<string, object>)r;
            if (Sim(res, "precisaLigar"))
            {
                if (Confirmar(Txt(res, "texto") + "\n\nSem ela o Windows não cria pontos. Ligar usa uma parte do disco e não toca nos seus arquivos.\n\nPosso ligar?"))
                    CriarPonto(true);
                return;
            }
            aviso = Txt(res, "texto");
            Registro.Programa("Ponto de restauração: " + aviso);
            if (Sim(res, "ok")) Analisar();
        });
    }

    // Roda o trabalho fora da janela. Só um por vez.
    // Pergunta de Sim ou Não, com a resposta guardada no registro.
    static bool Confirmar(string texto)
    {
        Registro.Programa("Perguntou: " + texto);
        var sim = MessageBox.Show(janela, Idioma.Tr(texto), "Pack Windows", MessageBoxButton.YesNo, MessageBoxImage.Question, MessageBoxResult.No) == MessageBoxResult.Yes;
        Registro.Usuario("Respondeu " + (sim ? "Sim" : "Não"));
        return sim;
    }

    static void Rodar(string nome, Func<object> trabalho, Action<object> depois)
    {
        if (ocupado != null) return;
        ocupado = nome;
        Registro.Programa("Começou: " + nome);
        var tempo = Stopwatch.StartNew();
        relogio = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        relogio.Tick += (o, e) => Legenda(tempo.Elapsed);
        relogio.Start();
        Mostrar();
        var fundo = new BackgroundWorker();
        fundo.DoWork += (o, e) => e.Result = trabalho();
        fundo.RunWorkerCompleted += (o, e) =>
        {
            relogio.Stop();
            ocupado = null;
            if (e.Error != null) { aviso = "Algo falhou. Tente de novo; se repetir, reinicie o PC. Detalhe técnico (PW-APP): " + e.Error.Message; Registro.Erro(nome + ": " + e.Error.Message); }
            else { Registro.Programa("Terminou: " + nome + " (" + (int)tempo.Elapsed.TotalSeconds + " s)"); depois(e.Result); }
            Mostrar();
        };
        fundo.RunWorkerAsync();
    }

    static Version Atual() { return Assembly.GetExecutingAssembly().GetName().Version; }

    // A chave só entra no programa depois que quem publica roda ferramentas\nova-chave.ps1.
    static string ChavePublica()
    {
        using (var s = Assembly.GetExecutingAssembly().GetManifestResourceStream("chave-publica.xml"))
        {
            if (s == null) return null;
            using (var r = new StreamReader(s)) return r.ReadToEnd().Trim();
        }
    }

    // Pergunta ao GitHub se saiu versão nova. Sem chave, sem internet ou com erro, segue como está.
    static void ProcurarVersao()
    {
        var chave = ChavePublica();
        if (chave == null) return;
        ThreadPool.QueueUserWorkItem(x =>
        {
            try
            {
                var json = System.Text.Encoding.UTF8.GetString(Atualizacao.Baixar("https://api.github.com/repos/devchell/pack-windows/releases/latest", 1 << 20));
                var l = Atualizacao.Lancamento(json);
                if (l == null || !Atualizacao.MaisNova(new Version(l[0]), Atual())) return;
                janela.Dispatcher.BeginInvoke(new Action(() => QuandoLivre(() =>
                {
                    if (Confirmar("Saiu a versão " + l[0] + ". Atualizar agora?")) Atualizar(l, chave);
                })));
            }
            catch (Exception e) { Registro.Erro("Procurar versão nova: " + e.Message); }
        });
    }

    // Espera o programa ficar parado, para não perguntar nem reiniciar no meio de uma tarefa.
    static void QuandoLivre(Action acao)
    {
        var espera = new DispatcherTimer { Interval = TimeSpan.FromSeconds(1) };
        espera.Tick += (o, e) =>
        {
            if (ocupado != null || TarefaRodando()) return;
            espera.Stop();
            acao();
        };
        espera.Start();
    }

    static void Atualizar(string[] l, string chave)
    {
        aviso = "";
        Rodar("atualizar", () =>
        {
            try { return (object)new[] { Atualizacao.Baixar(l[1], 50 << 20), Atualizacao.Baixar(l[2], 4096) }; }
            catch (Exception e) { return e; }
        }, r =>
        {
            var erro = r as Exception;
            if (erro != null) NaoAtualizou(erro);
            else QuandoLivre(() =>
            {
                var arquivos = (byte[][])r;
                try
                {
                    Atualizacao.Trocar(Assembly.GetExecutingAssembly().Location, arquivos[0], arquivos[1], chave, Atual(),
                        caminho => { unico.Close(); Atualizacao.Abrir(caminho); });
                    janela.Close();
                }
                catch (Exception e) { NaoAtualizou(e); }
            });
        });
    }

    static void NaoAtualizou(Exception e)
    {
        aviso = "Não deu para atualizar. Você continua na versão atual. Baixe a nova em github.com/devchell/pack-windows/releases. Detalhe técnico (PW-APP): " + e.Message;
        Registro.Erro("Atualizar: " + e.Message);
        Mostrar();
    }

    static void Legenda(TimeSpan t)
    {
        if (ocupado == "analise") sub.Text = Idioma.Tr("Analisando o PC, só leitura. " + t.ToString(@"mm\:ss"));
        else if (ocupado == "ponto") sub.Text = Idioma.Tr("Criando o ponto de restauração. " + t.ToString(@"mm\:ss"));
        else if (ocupado == "cache") sub.Text = Idioma.Tr("Abrindo");
        else if (ocupado == "atualizar") sub.Text = Idioma.Tr("Baixando a versão nova. " + t.ToString(@"mm\:ss"));
        else sub.Text = Idioma.Tr(dados == null ? "" : "Atualizado em " + Txt(dados, "data").Replace(" ", " às "));
    }

    static void Ir(string id)
    {
        atual = id;
        if (id != "config") resultadoExportar = "";
        Registro.Programa("Tela: " + id);
        Mostrar();
        ((ScrollViewer)janela.FindName("Rolagem")).ScrollToTop();
        foreach (Button b in nav.Children) if ((string)b.Tag == id) b.Focus();
    }

    // Em janela, só a barra se mexe. Na tela cheia, ocupa a área útil do monitor e o painel acompanha a barra.
    static void Ajustar()
    {
        if (janela.WindowState == WindowState.Minimized) return;
        var raiz = (Grid)janela.FindName("Raiz");
        var painel = (Grid)janela.FindName("Painel");
        var barra = (Grid)janela.FindName("Barra");
        double l = 1360, a = 790;
        if (telaCheia)
        {
            double escala = Math.Min(1, Math.Min(janela.ActualWidth / l, janela.ActualHeight / a));
            l = janela.ActualWidth / escala;
            a = janela.ActualHeight / escala;
        }
        raiz.Width = l; raiz.Height = a;

        barra.Height = telaCheia ? a : 750;
        barra.Margin = new Thickness(0, telaCheia ? 0 : 20, 0, 0);
        barra.HorizontalAlignment = telaCheia ? HorizontalAlignment.Left : HorizontalAlignment.Right;
        painel.Height = telaCheia ? a : 750;
        Moldura(barra, 24, 28);
        Moldura(painel, 28, 36);
        if (telaCheia) raiz.SetResourceReference(Panel.BackgroundProperty, "win");
        else raiz.ClearValue(Panel.BackgroundProperty);
        AjustarPainel(false);
    }

    // O primeiro filho é o fundo: cantos e sombra somem na tela cheia.
    static void Moldura(Grid grade, double raio, double desfoque)
    {
        var fundo = (Border)grade.Children[0];
        fundo.CornerRadius = new CornerRadius(telaCheia ? 0 : raio);
        fundo.Effect = telaCheia || !Sombras ? null : new System.Windows.Media.Effects.DropShadowEffect { BlurRadius = desfoque, ShadowDepth = 10, Direction = 270, Opacity = 0.28 };
    }

    static void AjustarPainel(bool animar)
    {
        var painel = (Grid)janela.FindName("Painel");
        double menu = recolhida ? 76 : 200;
        double largura = telaCheia ? ((Grid)janela.FindName("Raiz")).Width - menu : 1104;
        var margem = telaCheia ? new Thickness(menu, 0, 0, 0) : new Thickness(236, 20, 0, 0);
        if (animar && Completo && telaCheia)
        {
            var tempo = TimeSpan.FromMilliseconds(300);
            painel.BeginAnimation(FrameworkElement.WidthProperty, new DoubleAnimation(painel.ActualWidth, largura, tempo) { EasingFunction = Suave });
            painel.BeginAnimation(FrameworkElement.MarginProperty, new ThicknessAnimation(painel.Margin, margem, tempo) { EasingFunction = Suave });
        }
        else
        {
            painel.BeginAnimation(FrameworkElement.WidthProperty, null);
            painel.BeginAnimation(FrameworkElement.MarginProperty, null);
        }
        painel.Width = largura;
        painel.Margin = margem;
    }

    // Maximizar uma janela sem borda cobre a barra de tarefas. Por isso a janela é esticada até a área útil.
    static void TelaCheia()
    {
        if (animandoJanela) return;
        telaCheia = !telaCheia;
        if (telaCheia) antesDaTelaCheia = new Rect(janela.Left, janela.Top, janela.Width, janela.Height);
        var botao = (Button)janela.FindName("TelaCheia");
        RotularTelaCheia();
        ((System.Windows.Shapes.Path)janela.FindName("IconeTela")).Data = Geometry.Parse(telaCheia ? "M0,3 H8 V11 H0 Z M3,3 V0 H11 V8 H8" : "M0,0 H11 V11 H0 Z");
        Redimensionar(telaCheia ? AreaUtil() : antesDaTelaCheia);
    }

    static void Ocupar(Rect r)
    {
        janela.Left = r.Left; janela.Top = r.Top;
        janela.Width = r.Width; janela.Height = r.Height;
        janela.UpdateLayout();
    }

    [StructLayout(LayoutKind.Sequential)]
    struct Retangulo { public int Esquerda, Topo, Direita, Base; }

    [StructLayout(LayoutKind.Sequential)]
    struct InfoMonitor { public int Tamanho; public Retangulo Tela, Util; public int Marcas; }

    [DllImport("user32.dll")]
    static extern IntPtr MonitorFromWindow(IntPtr janela, int padrao);

    [DllImport("user32.dll", EntryPoint = "GetMonitorInfoW")]
    static extern bool GetMonitorInfo(IntPtr monitor, ref InfoMonitor info);

    // Área sem a barra de tarefas, no monitor onde a janela está.
    static Rect AreaUtil()
    {
        var info = new InfoMonitor { Tamanho = Marshal.SizeOf(typeof(InfoMonitor)) };
        var origem = PresentationSource.FromVisual(janela);
        if (origem == null || !GetMonitorInfo(MonitorFromWindow(new WindowInteropHelper(janela).Handle, 2), ref info)) return SystemParameters.WorkArea;
        var escala = origem.CompositionTarget.TransformFromDevice;
        return new Rect(escala.Transform(new Point(info.Util.Esquerda, info.Util.Topo)), escala.Transform(new Point(info.Util.Direita, info.Util.Base)));
    }

    static void Recolher()
    {
        recolhida = !recolhida;
        Gravar("barra.txt", recolhida ? "recolhida" : "aberta");
        AjustarBarra(true);
        Mostrar();
        if (!recolhida)
        {
            int i = 0;
            foreach (Button b in nav.Children) Entrar((TextBlock)((StackPanel)b.Content).Children[1], -12, 0, 60 + 18 * i++);
            Entrar((TextBlock)janela.FindName("NomeApp"), -12, 0, 80);
        }
    }

    static void AjustarBarra(bool animar)
    {
        var barra = (Grid)janela.FindName("Barra");
        double largura = recolhida ? 76 : 200;
        if (animar && Completo)
            barra.BeginAnimation(FrameworkElement.WidthProperty, new DoubleAnimation(barra.ActualWidth, largura, TimeSpan.FromMilliseconds(300)) { EasingFunction = Suave });
        else { barra.BeginAnimation(FrameworkElement.WidthProperty, null); }
        barra.Width = largura;
        if (telaCheia) AjustarPainel(animar);

        ((StackPanel)janela.FindName("Marca")).Margin = new Thickness(recolhida ? 11 : 10, 0, 0, 22);
        var escondido = recolhida ? Visibility.Collapsed : Visibility.Visible;
        ((TextBlock)janela.FindName("NomeApp")).Visibility = escondido;
        ((TextBlock)janela.FindName("RotuloRecolher")).Visibility = escondido;

        var seta = (System.Windows.Shapes.Path)janela.FindName("Seta");
        seta.Data = Icone(recolhida ? "arrow-left" : "arrow-right", 14, Brushes.White).Data;

        var botao = (Button)janela.FindName("Recolher");
        string nome = Idioma.Tr(recolhida ? "Expandir menu" : "Recolher menu");
        botao.ToolTip = nome;
        System.Windows.Automation.AutomationProperties.SetName(botao, nome);
    }

    static void RotularTelaCheia()
    {
        var botao = (Button)janela.FindName("TelaCheia");
        botao.ToolTip = Idioma.Tr(telaCheia ? "Sair da tela cheia (F11)" : "Tela cheia (F11)");
        System.Windows.Automation.AutomationProperties.SetName(botao, Idioma.Tr(telaCheia ? "Sair da tela cheia" : "Tela cheia"));
    }

    static void Mostrar()
    {
        var comFoco = Keyboard.FocusedElement as Button;
        string nomeFoco = comFoco != null && comFoco.Tag != null ? (string)comFoco.Tag : null;

        // a entrada só acontece quando a tela muda ou quando os dados chegam, não a cada atualização
        string tela = atual + (dados == null ? "" : "+");
        bool chegou = janela.IsLoaded && tela != telaMostrada;
        int pos = 0;
        for (int i = 0; i < Menu.Length; i++) if (Menu[i][0] == atual) pos = i;
        if (atual == "config") pos = Menu.Length;
        double lado = pos > posMostrada ? 34 : pos < posMostrada ? -34 : 0;
        if (chegou) { telaMostrada = tela; posMostrada = pos; }

        nav.Children.Clear();
        foreach (var m in Menu)
        {
            string id = m[0];
            bool ativo = id == atual;
            var linha = new StackPanel { Orientation = Orientation.Horizontal };
            string desenho = m[2];
            var icone = Icone(desenho, 16, Cor(ativo ? "#121214" : "#B9BAC0"));
            linha.Children.Add(icone);
            linha.Children.Add(new TextBlock { Text = Idioma.Tr(m[1]), Margin = new Thickness(14, 0, 0, 0), Visibility = recolhida ? Visibility.Collapsed : Visibility.Visible, FontWeight = ativo ? FontWeights.Bold : FontWeights.Medium, Foreground = Cor(ativo ? "#121214" : "#D6D7DB") });
            var b = new Button
            {
                Style = (Style)janela.FindResource("botao"), Content = linha, Tag = id, HorizontalContentAlignment = HorizontalAlignment.Left, Margin = new Thickness(0, 0, 0, 2),
                Background = ativo ? Cor("#F4F4F1") : Brushes.Transparent, Padding = new Thickness(18, 0, 0, 0), ToolTip = recolhida ? Idioma.Tr(m[1]) : null
            };
            System.Windows.Automation.AutomationProperties.SetName(b, Idioma.Tr(m[1]));
            b.Click += (o, e) => Ir(id);
            b.MouseEnter += (o, e) => Gesto(icone, desenho);
            nav.Children.Add(b);
            if (ativo && chegou) Gesto(icone, desenho);
        }

        DesenharModos();

        foreach (var m in Menu) if (m[0] == atual) titulo.Text = Idioma.Tr(m[1]);
        if (atual == "config") titulo.Text = Idioma.Tr("Configurações");
        Legenda(TimeSpan.Zero);
        pagina.Children.Clear();
        Desenhar(atual);
        if (chegou)
        {
            int ordem = 0;
            foreach (FrameworkElement bloco in pagina.Children) Entrar(bloco, lado, lado == 0 ? 18 : 0, 55 * Math.Min(ordem++, 7));
            if (anelNovo != null) Desenhar(anelNovo, anelComprimento, 12);
        }

        if (nomeFoco != null)
            foreach (Panel p in atual == "config" ? new Panel[] { nav, temas, pagina } : new Panel[] { nav, temas }) Focar(p, nomeFoco);
    }

    static void Tema()
    {
        string[][] cores = {
            new[] { "win", "#EEEDEA", "#141518" }, new[] { "card", "#FFFFFF", "#1D1F23" }, new[] { "txt", "#141414", "#F2F2F0" },
            new[] { "sub", "#66666A", "#9A9CA3" }, new[] { "linha", "#ECEBE8", "#2C2E33" }, new[] { "forte", "#121214", "#F4F4F1" },
            new[] { "sforte", "#FFFFFF", "#141416" }, new[] { "msub", "#A5A5AA", "#5C5D62" }, new[] { "mbox", "#25262A", "#E6E5E1" },
            new[] { "alerta", "#9A5B00", "#E0A33B" }, new[] { "barra", "#121214", "#08090A" },
        };
        foreach (var c in cores) janela.Resources[c[0]] = Cor(c[escuro ? 2 : 1]);
    }

    static string Arquivo(string nome)
    {
        return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "PackWindows", nome);
    }

    // preferências da janela. Se não der para ler ou gravar, o programa segue com o padrão.
    static string Ler(string nome)
    {
        try { return File.Exists(Arquivo(nome)) ? File.ReadAllText(Arquivo(nome)).Trim() : ""; }
        catch (IOException) { return ""; }
        catch (UnauthorizedAccessException) { return ""; }
    }

    static void Gravar(string nome, string valor)
    {
        try
        {
            Directory.CreateDirectory(Path.GetDirectoryName(Arquivo(nome)));
            File.WriteAllText(Arquivo(nome), valor);
        }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
    }

    // Sistema acompanha o tema do Windows. Claro e Escuro valem até o usuário trocar.
    static readonly string[][] Modos = {
        new[] { "sistema", "Sistema", "display" }, new[] { "claro", "Claro", "sun" }, new[] { "escuro", "Escuro", "moon" }
    };

    static string ModoSalvo()
    {
        string salvo = Ler("tema.txt");
        return salvo == "claro" || salvo == "escuro" ? salvo : "sistema";
    }

    static bool SistemaEscuro()
    {
        try
        {
            using (var k = Registry.CurrentUser.OpenSubKey(@"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"))
                return k != null && Convert.ToInt32(k.GetValue("AppsUseLightTheme", 1)) == 0;
        }
        catch (Exception) { return false; }
    }

    static bool Escuro() { return modo == "sistema" ? SistemaEscuro() : modo == "escuro"; }

    static void SistemaMudou(object remetente, UserPreferenceChangedEventArgs e)
    {
        janela.Dispatcher.BeginInvoke(new Action(() =>
        {
            if (modo == "sistema" && escuro != SistemaEscuro()) Repintar();
        }));
    }

    static void Repintar()
    {
        escuro = Escuro();
        Tema();
        Ajustar();
        Mostrar();
    }

    static void EscolherModo(string novo)
    {
        bool antes = escuro;
        modo = novo;
        Gravar("tema.txt", modo);
        Repintar();
        if (antes != escuro) Piscar((Grid)janela.FindName("Conteudo"), 0.15, 360);
    }

    // Um botão que passa para o próximo tema. Menu aberto mostra também o nome.
    static void DesenharModos()
    {
        temas.Children.Clear();
        int pos = 0;
        for (int i = 0; i < Modos.Length; i++) if (Modos[i][0] == modo) pos = i;

        var seguinte = Modos[(pos + 1) % Modos.Length];
        var icone = Icone(Modos[pos][2], recolhida ? 18 : 14, Cor(recolhida ? "#F4F4F1" : "#B9BAC0"));
        var troca = new Button { Style = (Style)janela.FindResource("botao"), Background = Brushes.Transparent, Padding = new Thickness(0), Tag = "modo" };
        if (!recolhida)
        {
            var linha = new StackPanel { Orientation = Orientation.Horizontal };
            linha.Children.Add(icone);
            linha.Children.Add(new TextBlock { Text = Idioma.Tr(Modos[pos][1]), Foreground = Cor("#B9BAC0"), FontSize = 12, FontWeight = FontWeights.Normal, Margin = new Thickness(14, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center });
            troca.Content = linha;
            troca.Padding = new Thickness(20, 0, 0, 0);
            troca.HorizontalContentAlignment = HorizontalAlignment.Left;
        }
        else troca.Content = icone;
        string dica = Idioma.Tr("Tema: " + Modos[pos][1] + ". Clique para usar " + seguinte[1]);
        troca.ToolTip = dica;
        System.Windows.Automation.AutomationProperties.SetName(troca, dica);
        troca.Click += (o, e) => { EscolherModo(seguinte[0]); Focar(temas, "modo"); if (recolhida) Girar((Button)temas.Children[0]); };
        temas.Children.Add(troca);

        bool aqui = atual == "config";
        var engrenagem = Icone("gear", recolhida ? 18 : 14, Cor(aqui ? "#121214" : "#B9BAC0"));
        var ajustes = new Button { Style = (Style)janela.FindResource("botao"), Background = aqui ? Cor("#F4F4F1") : Brushes.Transparent, Padding = new Thickness(0), Tag = "config", ToolTip = Idioma.Tr("Configurações") };
        if (!recolhida)
        {
            var linha = new StackPanel { Orientation = Orientation.Horizontal };
            linha.Children.Add(engrenagem);
            linha.Children.Add(new TextBlock { Text = Idioma.Tr("Configurações"), Foreground = Cor(aqui ? "#121214" : "#B9BAC0"), FontSize = 12, FontWeight = aqui ? FontWeights.Bold : FontWeights.Normal, Margin = new Thickness(14, 0, 0, 0), VerticalAlignment = VerticalAlignment.Center });
            ajustes.Content = linha;
            ajustes.Padding = new Thickness(20, 0, 0, 0);
            ajustes.HorizontalContentAlignment = HorizontalAlignment.Left;
        }
        else ajustes.Content = engrenagem;
        System.Windows.Automation.AutomationProperties.SetName(ajustes, Idioma.Tr("Configurações"));
        ajustes.Click += (o, e) => Ir("config");
        temas.Children.Add(ajustes);
    }

    static void Focar(Panel painel, string nome)
    {
        foreach (var filho in painel.Children)
        {
            var b = filho as Button;
            if (b != null && (string)b.Tag == nome) b.Focus();
            var borda = filho as Decorator;
            var dentro = (borda != null ? (object)borda.Child : filho) as Panel;
            if (dentro != null) Focar(dentro, nome);
        }
    }
}
