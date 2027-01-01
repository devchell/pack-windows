using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media.Animation;
using System.Windows.Media;
using System.Windows.Shapes;
using System.Windows.Threading;

// O que se sabe de uma tarefa demorada em andamento.
sealed class Atividade
{
    internal readonly DateTime Inicio = DateTime.Now;
    internal DateTime UltimoSinal = DateTime.Now, UltimoRuido = DateTime.MinValue;
    internal string Frase = "";
    internal int Pct = -1;
    internal long Cbs = -1, Dism = -1;
    // Só dá para dizer "parou" se antes foi possível ver o Windows trabalhando.
    internal bool Visto, Avisou;
    internal readonly Dictionary<int, double> Cpu = new Dictionary<int, double>();
    internal readonly List<string> Linhas = new List<string>();

    internal void Anotar(string texto)
    {
        // Aviso repetido só atualiza a hora, para não empurrar as etapas para fora da lista.
        if (Linhas.Count > 0 && Linhas[Linhas.Count - 1].EndsWith("   " + texto, StringComparison.Ordinal)) Linhas.RemoveAt(Linhas.Count - 1);
        Linhas.Add(DateTime.Now.ToString("HH:mm:ss") + "   " + texto);
        if (Linhas.Count > 4) Linhas.RemoveAt(0);
    }
}

static partial class Programa
{
    // Programas do Windows que fazem o trabalho pesado por trás das tarefas.
    static readonly Dictionary<string, string> Trabalhadores = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase)
    {
        { "DismHost", "Ferramenta de reparo do Windows (DismHost) trabalhando" },
        { "TiWorker", "Instalador do Windows (TiWorker) trabalhando" },
        { "TrustedInstaller", "Instalador do Windows (TrustedInstaller) trabalhando" },
        { "sfc", "Verificador de arquivos (sfc) trabalhando" },
        { "chkdsk", "Verificador de disco (chkdsk) trabalhando" },
        { "MpCmdRun", "Antivírus do Windows verificando" },
        { "MsMpEng", "Antivírus do Windows verificando" },
        { "cleanmgr", "Limpeza de disco do Windows trabalhando" },
        { "defrag", "Otimizador de disco do Windows trabalhando" }
    };
    static readonly Regex Relogio = new Regex(@"\s+\d+:\d\d$");
    static readonly Regex Parte = new Regex(@"Parte (\d+) de (\d+)");

    static DispatcherTimer observador;
    static TextBlock vPct, vGeral, vSinal, vRegistro;
    static Ellipse vPonto;
    static FrameworkElement vDetalhe, vCaixa;

    static void Observar()
    {
        if (observador != null) return;
        observador = new DispatcherTimer { Interval = TimeSpan.FromSeconds(2) };
        observador.Tick += (o, e) =>
        {
            foreach (var s in sessoes.Values) if (s.Ocupada) Amostrar(s);
            Detalhar();
        };
        observador.Start();
    }

    static void Amostrar(Sessao s)
    {
        var a = s.Atividade;
        string frase; int pct;
        lock (s.Trava) { frase = Relogio.Replace(s.Status, ""); pct = s.Pct; }
        var agora = DateTime.Now;

        // O relógio da tela anda sozinho: só conta mudança de etapa ou de porcentagem.
        if (frase != a.Frase || pct != a.Pct)
        {
            if (frase.Length > 0) a.Anotar(pct >= 0 ? frase + ": " + pct + "%" : frase);
            a.Frase = frase; a.Pct = pct; a.UltimoSinal = agora;
        }

        var windir = Environment.GetFolderPath(Environment.SpecialFolder.Windows);
        long gravou = Crescimento(System.IO.Path.Combine(windir, @"Logs\CBS\CBS.log"), ref a.Cbs)
                    + Crescimento(System.IO.Path.Combine(windir, @"Logs\DISM\dism.log"), ref a.Dism);

        string ocupado = null;
        foreach (var p in Process.GetProcesses())
            using (p)
            {
                if (!Trabalhadores.ContainsKey(p.ProcessName)) continue;
                try
                {
                    double total = p.TotalProcessorTime.TotalSeconds, antes;
                    if (a.Cpu.TryGetValue(p.Id, out antes) && total - antes > 0.2) ocupado = p.ProcessName;
                    a.Cpu[p.Id] = total;
                }
                catch (Exception) { } // processo protegido ou que acabou de fechar
            }

        if (gravou == 0 && ocupado == null) return;
        a.UltimoSinal = agora; a.Visto = true; a.Avisou = false;
        if ((agora - a.UltimoRuido).TotalSeconds < 8) return;
        a.UltimoRuido = agora;
        a.Anotar(ocupado != null ? Trabalhadores[ocupado] : "O Windows está escrevendo no registro dele");
    }

    // Quanto o arquivo cresceu desde a última olhada. A pasta demora a mostrar o tamanho de um arquivo aberto.
    static long Crescimento(string caminho, ref long anterior)
    {
        try
        {
            using (var f = new FileStream(caminho, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
            {
                long antes = anterior;
                anterior = f.Length;
                return antes >= 0 && anterior > antes ? anterior - antes : 0;
            }
        }
        catch (IOException) { return 0; }
        catch (UnauthorizedAccessException) { return 0; }
    }

    // Monta a parte do cartão que mostra porcentagem, sinal de vida e o que está acontecendo.
    // barra de andamento com um brilho que atravessa a parte cheia, espera 2 segundos e repete.
    // Sem porcentagem, o brilho sozinho mostra que a tarefa continua.
    const string ModeloBarra = @"<ControlTemplate xmlns='http://schemas.microsoft.com/winfx/2006/xaml/presentation' xmlns:x='http://schemas.microsoft.com/winfx/2006/xaml' TargetType='ProgressBar'>
  <Grid>
    <Border x:Name='PART_Track' Background='{TemplateBinding Background}' CornerRadius='3'/>
    <Grid x:Name='PART_Indicator' HorizontalAlignment='Left'>
      <Border x:Name='Cheio' Background='{TemplateBinding Foreground}' CornerRadius='3'/>
      <Border x:Name='Brilho' Background='{DynamicResource sforte}' CornerRadius='3' Opacity='0'/>
    </Grid>
  </Grid>
  <ControlTemplate.Triggers>
    <Trigger Property='IsIndeterminate' Value='True'>
      <Setter TargetName='Cheio' Property='Opacity' Value='0'/>
      <Setter TargetName='Brilho' Property='Background' Value='{DynamicResource forte}'/>
    </Trigger>
  </ControlTemplate.Triggers>
</ControlTemplate>";

    static ProgressBar NovaBarra()
    {
        var barra = new ProgressBar { Height = 10, Maximum = 100, Margin = new Thickness(0, 8, 0, 0), Template = (ControlTemplate)System.Windows.Markup.XamlReader.Parse(ModeloBarra) };
        barra.SetResourceReference(Control.ForegroundProperty, "forte");
        barra.SetResourceReference(Control.BackgroundProperty, "linha");
        barra.Loaded += (o, e) =>
        {
            if (!Movimento) return;
            barra.ApplyTemplate();
            var brilho = (Border)barra.Template.FindName("Brilho", barra);
            var passo = new TranslateTransform(-0.7, 0);
            var mascara = new LinearGradientBrush { StartPoint = new Point(0, 0), EndPoint = new Point(1, 0), RelativeTransform = passo };
            mascara.GradientStops.Add(new GradientStop(Colors.Transparent, 0.3));
            mascara.GradientStops.Add(new GradientStop(Color.FromArgb(150, 0, 0, 0), 0.5));
            mascara.GradientStops.Add(new GradientStop(Colors.Transparent, 0.7));
            brilho.OpacityMask = mascara;
            brilho.Opacity = 1;
            var volta = new DoubleAnimationUsingKeyFrames { Duration = TimeSpan.FromSeconds(3.1), RepeatBehavior = RepeatBehavior.Forever };
            volta.KeyFrames.Add(new LinearDoubleKeyFrame(-0.7, KeyTime.FromTimeSpan(TimeSpan.Zero)));
            volta.KeyFrames.Add(new LinearDoubleKeyFrame(0.7, KeyTime.FromTimeSpan(TimeSpan.FromSeconds(1.1))));
            passo.BeginAnimation(TranslateTransform.XProperty, volta);
        };
        return barra;
    }

    static void CartaoDeAndamento(StackPanel topo, StackPanel coluna)
    {
        var linha = new DockPanel();
        vPct = T("", 24, "txt", FontWeights.Bold);
        vPct.Margin = new Thickness(12, 0, 0, 0);
        DockPanel.SetDock(vPct, Dock.Right);
        linha.Children.Add(vPct);
        vStatus = T("", 13, "txt");
        vStatus.VerticalAlignment = VerticalAlignment.Bottom;
        linha.Children.Add(vStatus);
        coluna.Children.Add(linha);

        vBarra = NovaBarra();
        coluna.Children.Add(vBarra);
        vGeral = T("", 12, "sub");
        vGeral.Margin = new Thickness(0, 6, 0, 0);
        coluna.Children.Add(vGeral);

        var detalhe = new StackPanel();
        var sinal = new DockPanel { Margin = new Thickness(0, 12, 0, 0) };
        vPonto = new Ellipse { Width = 8, Height = 8, Margin = new Thickness(0, 5, 8, 0), VerticalAlignment = VerticalAlignment.Top };
        DockPanel.SetDock(vPonto, Dock.Left);
        sinal.Children.Add(vPonto);
        vSinal = T("", 13, "txt");
        sinal.Children.Add(vSinal);
        detalhe.Children.Add(sinal);

        var caixa = new StackPanel { Margin = new Thickness(0, 12, 0, 0) };
        caixa.Children.Add(T("O que está acontecendo", 12, "sub", FontWeights.SemiBold));
        vRegistro = T("", 12, "sub");
        vRegistro.Margin = new Thickness(0, 4, 0, 0);
        caixa.Children.Add(vRegistro);
        detalhe.Children.Add(caixa);
        vCaixa = caixa;
        vDetalhe = detalhe;
        topo.Children.Add(detalhe);
    }

    static void Detalhar()
    {
        var s = vista;
        if (s == null || atual != s.Pagina || vDetalhe == null) return;
        string status; int pct; bool rodando;
        lock (s.Trava) { status = s.Status; pct = s.Pct; rodando = s.Espera == Espera.Nada; }
        var a = s.Atividade;

        vPct.Text = rodando && pct >= 0 ? pct + "%" : "";
        var m = Parte.Match(status);
        int parte = 0, total = 0;
        if (m.Success) { parte = int.Parse(m.Groups[1].Value); total = int.Parse(m.Groups[2].Value); }
        vGeral.Text = Idioma.Tr(total > 0 ? "Reparo inteiro: cerca de " + ((parte - 1) * 100 + Math.Max(0, pct)) / total + "%" : "");
        vGeral.Visibility = total > 0 ? Visibility.Visible : Visibility.Collapsed;

        var duracao = DateTime.Now - a.Inicio;
        vDetalhe.Visibility = rodando && duracao.TotalSeconds >= 5 ? Visibility.Visible : Visibility.Collapsed;
        if (vDetalhe.Visibility != Visibility.Visible) return;

        vCaixa.Visibility = a.Linhas.Count > 0 ? Visibility.Visible : Visibility.Collapsed;
        vRegistro.Text = string.Join("\n", a.Linhas.ConvertAll<string>(Idioma.Tr).ToArray());

        var parado = DateTime.Now - a.UltimoSinal;
        var minutos = (int)parado.TotalMinutes;
        string frase, cor = "#C98A1B";
        if (parado.TotalSeconds < 60)
        {
            frase = "Ainda trabalhando. Último sinal há " + (int)parado.TotalSeconds + " s.";
            cor = "#2E9E5B";
        }
        else if (!a.Visto) frase = "Sem novidade há " + minutos + " min. Pode deixar rodando.";
        else if (minutos < 10) frase = "Sem sinal novo há " + minutos + " min. Isso é comum, pode deixar rodando.";
        else if (minutos < 30) frase = "Nenhum sinal há " + minutos + " min. Ainda pode ser normal: espere mais um pouco e não feche a janela.";
        else
        {
            frase = "Nenhum sinal há " + minutos + " min, parece que o Windows parou. Não desligue o PC agora: mande uma foto desta tela em github.com/devchell/pack-windows/issues.";
            cor = "#D9534F";
            if (!a.Avisou) { a.Avisou = true; Registro.Programa(s.Pagina + ": sem sinal do Windows há " + minutos + " min"); }
        }
        vSinal.Text = Idioma.Tr(frase);
        vPonto.Fill = Cor(cor);
    }
}
