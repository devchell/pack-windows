// O conteúdo de cada tela, montado a partir da leitura do PC.
using System;
using System.Collections;
using System.Collections.Generic;
using System.Diagnostics;
using System.Globalization;
using System.IO;
using System.Text;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;
using System.Windows.Shapes;
using Path = System.Windows.Shapes.Path;

static partial class Programa
{
    static readonly CultureInfo Br = CultureInfo.GetCultureInfo("pt-BR");
    static readonly FontFamily Numeros = new FontFamily("Bahnschrift");

    // ---------- leitura dos dados ----------
    static object Val(Dictionary<string, object> d, string chave) { object v; return d != null && d.TryGetValue(chave, out v) ? v : null; }
    static string Txt(Dictionary<string, object> d, string chave) { return Convert.ToString(Val(d, chave)) ?? ""; }
    static long Num(Dictionary<string, object> d, string chave) { object v = Val(d, chave); return v == null ? 0 : Convert.ToInt64(v); }
    static bool Sim(Dictionary<string, object> d, string chave) { object v = Val(d, chave); return v != null && Convert.ToBoolean(v); }
    static Dictionary<string, object> Obj(Dictionary<string, object> d, string chave) { return Val(d, chave) as Dictionary<string, object> ?? new Dictionary<string, object>(); }
    static List<object> Lista(Dictionary<string, object> d, string chave)
    {
        var l = new List<object>();
        var e = Val(d, chave) as IEnumerable;
        if (e != null && !(e is string) && !(e is IDictionary)) foreach (var i in e) l.Add(i);
        return l;
    }

    static string Tamanho(long bytes)
    {
        double gb = bytes / 1073741824.0;
        if (gb >= 10) return gb.ToString("N0", Br) + " GB";
        if (gb >= 1) return gb.ToString("N1", Br) + " GB";
        return (bytes / 1048576.0).ToString("N0", Br) + " MB";
    }

    // ---------- peças ----------
    static SolidColorBrush Cor(string hex) { var b = new SolidColorBrush((Color)ColorConverter.ConvertFromString(hex)); b.Freeze(); return b; }

    static Path Icone(string nome, double tam, Brush cor)
    {
        return new Path { Data = Geometry.Parse(Icones.Caminho(nome)), Fill = cor, Width = tam, Height = tam, Stretch = Stretch.Uniform, VerticalAlignment = VerticalAlignment.Center };
    }

    static TextBlock T(string texto, double tam, string cor, FontWeight peso)
    {
        var t = new TextBlock { Text = Idioma.Tr(texto), FontSize = tam, FontWeight = peso, TextWrapping = TextWrapping.Wrap };
        t.SetResourceReference(TextBlock.ForegroundProperty, cor);
        return t;
    }
    static TextBlock T(string texto, double tam, string cor) { return T(texto, tam, cor, FontWeights.Normal); }
    static T Pos<T>(T e, double esq, double topo, double dir, double baixo) where T : FrameworkElement { e.Margin = new Thickness(esq, topo, dir, baixo); return e; }

    static Border Cartao(UIElement filho, double raio)
    {
        var b = new Border { CornerRadius = new CornerRadius(raio), Child = filho };
        b.SetResourceReference(Border.BackgroundProperty, "card");
        return b;
    }

    static Button Botao(string texto, bool cheio, Action clique)
    {
        var b = new Button { Style = (Style)janela.FindResource("botao"), Content = Idioma.Tr(texto), HorizontalContentAlignment = HorizontalAlignment.Center, Tag = "acao:" + texto };
        if (cheio) { b.SetResourceReference(Control.BackgroundProperty, "forte"); b.SetResourceReference(Control.ForegroundProperty, "sforte"); }
        else
        {
            // Com fundo próprio: a borda sozinha some em cima do fundo da janela no tema claro.
            b.SetResourceReference(Control.BackgroundProperty, "card");
            b.BorderThickness = new Thickness(1.5);
            b.SetResourceReference(Control.ForegroundProperty, "txt");
            b.SetResourceReference(Control.BorderBrushProperty, "linha");
        }
        b.Click += (o, e) => clique();
        return b;
    }

    static Border Traco() { var b = new Border { Height = 1 }; b.SetResourceReference(Border.BackgroundProperty, "linha"); return b; }

    static System.Windows.Shapes.Shape anelNovo;
    static double anelComprimento;

    static void Desenhar(string id)
    {
        anelNovo = null;
        if (aviso.Length > 0)
        {
            var t = T(aviso, 13, "txt", FontWeights.SemiBold);
            System.Windows.Automation.AutomationProperties.SetLiveSetting(t, System.Windows.Automation.AutomationLiveSetting.Assertive);
            pagina.Children.Add(Pos(Cartao(Pos(t, 20, 14, 20, 14), 14), 0, 0, 0, 12));
        }
        if (id == "inicio") Inicio();
        else if (id == "meupc") MeuPC();
        else if (id == "restauracao") Restauracao();
        else if (id == "config") Config();
        else if (Scripts.ContainsKey(id)) Categoria(id);
        else EmBreve();
    }

    // ---------- Início ----------
    class Pendencia
    {
        public string Id, Icone, Titulo, Detalhe;
        public Action Clique;
        public string Botao = "Executar";
    }

    // O que a pessoa mandou ignorar. Vale até fechar o programa ou analisar de novo.
    static readonly HashSet<string> ignoradas = new HashSet<string>();

    static List<Pendencia> Pendencias()
    {
        var l = new List<Pendencia>();
        var ponto = Obj(dados, "ponto");
        var av = Obj(dados, "antivirus");
        if (Sim(ponto, "lido") && Num(ponto, "total") == 0)
            l.Add(new Pendencia { Id = "ponto", Icone = "clock-rotate-left", Titulo = "Nenhum ponto de restauração", Detalhe = "Sem ele, não há como voltar atrás.", Clique = () => { Ir("restauracao"); CriarPonto(false); } });
        else if (Sim(ponto, "lido") && Num(ponto, "dias") > 7)
            l.Add(new Pendencia { Id = "ponto", Icone = "clock-rotate-left", Titulo = "Último ponto de restauração há " + Num(ponto, "dias") + " dias", Detalhe = "Crie outro antes de mexer no PC.", Clique = () => { Ir("restauracao"); CriarPonto(false); } });
        if (Lista(dados, "defeitos").Count > 0)
            l.Add(new Pendencia { Id = "defeitos", Icone = "microchip", Titulo = Lista(dados, "defeitos").Count + " aparelho(s) com erro no Windows", Detalhe = "O conserto depende de cada aparelho.", Botao = "Ver", Clique = () => Ir("meupc") });
        if (FaltaReiniciar || Sim(dados, "reiniciar"))
            l.Add(new Pendencia { Id = "reiniciar", Icone = "clock-rotate-left", Titulo = "O Windows está esperando reiniciar", Detalhe = "Uma atualização só termina depois disso.", Clique = Reiniciar });
        var reparo = new System.IO.FileInfo(System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData), "PackWindows\\reparo.json"));
        if (reparo.Exists && (DateTime.Now - reparo.LastWriteTime).TotalDays <= 7)
            l.Add(new Pendencia { Id = "reparo", Icone = "microchip", Titulo = "Um reparo ficou pela metade", Detalhe = "Continua do passo em que parou.", Clique = () => Executar("reparo") });
        if (Num(av, "dias") > 7)
            l.Add(new Pendencia { Id = "antivirus", Icone = "shield-halved", Titulo = Num(av, "dias") + " dias sem verificação de vírus", Detalhe = "A verificação rápida leva alguns minutos.", Clique = () => Executar("seguranca", "8", "1") });
        if (Num(dados, "temporarios") >= 536870912)
            l.Add(new Pendencia { Id = "temporarios", Icone = "broom", Titulo = Tamanho(Num(dados, "temporarios")) + " de arquivos temporários antigos", Detalhe = "Downloads e documentos ficam de fora.", Clique = () => Executar("limpeza", "2", "3") });
        if (Num(dados, "inicio") >= 8)
            l.Add(new Pendencia { Id = "inicio", Icone = "rocket", Titulo = Num(dados, "inicio") + " programas abrem com o Windows", Detalhe = "Veja a lista e escolha o que desligar.", Clique = () => Executar("processos", "3") });
        l.RemoveAll(p => ignoradas.Contains(p.Id));
        return l;
    }

    static void Reiniciar()
    {
        if (!Confirmar("Reiniciar o computador agora? Salve o que estiver aberto antes.")) return;
        Registro.Programa("Reiniciando o computador.");
        try { Process.Start(System.IO.Path.Combine(Environment.SystemDirectory, "shutdown.exe"), "/r /t 0"); }
        catch (Exception e) { aviso = "Não consegui reiniciar: " + e.Message; Registro.Erro(aviso); Mostrar(); }
    }

    static void Abrir(string alvo)
    {
        Registro.Programa("Abrindo " + alvo);
        // Só endereços e programas do próprio Windows. O explorer abre sem herdar o administrador.
        try { Process.Start(System.IO.Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Windows), "explorer.exe"), alvo); }
        catch (Exception e) { aviso = "Não consegui abrir: " + e.Message; Registro.Erro(aviso); Mostrar(); }
    }

    static void Inicio()
    {
        var itens = dados == null ? new List<Pendencia>() : Pendencias();
        var topo = new Grid { Height = 286 };
        topo.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(700) });
        topo.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(16) });
        topo.ColumnDefinitions.Add(new ColumnDefinition());

        var hero = new StackPanel { Margin = new Thickness(32, 28, 32, 24) };
        string frase = dados == null ? "Conhecendo o seu PC"
            : itens.Count == 0 ? "Nada pedindo atenção" : itens.Count == 1 ? "1 coisa pede atenção" : itens.Count + " coisas pedem atenção";
        hero.Children.Add(T(frase, 30, "sforte", FontWeights.Bold));
        hero.Children.Add(Pos(T("A análise só lê. Ela não altera nada no computador.", 13, "msub"), 0, 4, 0, 14));
        var de_novo = new Button { Style = (Style)janela.FindResource("botao"), HorizontalAlignment = HorizontalAlignment.Left, Tag = "acao:analisar", IsEnabled = ocupado == null };
        var conteudo = new StackPanel { Orientation = Orientation.Horizontal };
        var lupa = Icone("magnifying-glass", 14, null);
        lupa.SetResourceReference(Shape.FillProperty, "forte");
        conteudo.Children.Add(lupa);
        if (ocupado == "analise") EmEspera(lupa);
        else de_novo.MouseEnter += (o, e) => Gesto(lupa, "magnifying-glass");
        conteudo.Children.Add(Pos(new TextBlock { Text = Idioma.Tr(ocupado == "analise" ? "Analisando" : "Analisar de novo") }, 10, 0, 0, 0));
        de_novo.Content = conteudo;
        System.Windows.Automation.AutomationProperties.SetName(de_novo, Idioma.Tr("Analisar de novo"));
        de_novo.SetResourceReference(Control.BackgroundProperty, "sforte");
        de_novo.SetResourceReference(Control.ForegroundProperty, "forte");
        de_novo.Click += (o, e) => { aviso = ""; ignoradas.Clear(); Analisar(); };
        hero.Children.Add(de_novo);
        if (dados != null)
        {
            var av = Obj(dados, "antivirus");
            var minis = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 24, 0, 0) };
            string[][] m = {
                new[] { Tamanho(Num(dados, "temporarios")), "de temporários antigos" },
                new[] { Num(dados, "inicio").ToString(), "abrem com o Windows" },
                new[] { Num(av, "dias") < 0 ? "?" : Num(av, "dias") == 0 ? "hoje" : Num(av, "dias") + (Num(av, "dias") == 1 ? " dia" : " dias"), Num(av, "dias") == 0 ? "verificação de vírus" : "sem verificar vírus" },
            };
            foreach (var par in m)
            {
                var s = new StackPanel { Margin = new Thickness(16, 8, 8, 10) };
                var v = T(par[0], 30, "sforte", FontWeights.SemiBold);
                v.FontFamily = Numeros;
                s.Children.Add(v);
                s.Children.Add(T(par[1], 12, "msub"));
                var caixa = new Border { Width = 200, CornerRadius = new CornerRadius(14), Child = s, Margin = new Thickness(0, 0, 12, 0) };
                caixa.SetResourceReference(Border.BackgroundProperty, "mbox");
                minis.Children.Add(caixa);
            }
            hero.Children.Add(minis);
        }
        var fundoHero = new Border { CornerRadius = new CornerRadius(24), Child = hero };
        fundoHero.SetResourceReference(Border.BackgroundProperty, "forte");
        topo.Children.Add(fundoHero);
        var cartaoPonto = CartaoPonto();
        Grid.SetColumn(cartaoPonto, 2);
        topo.Children.Add(cartaoPonto);
        pagina.Children.Add(topo);
        if (dados == null) return;

        var quatro = new System.Windows.Controls.Primitives.UniformGrid { Columns = 4, Margin = new Thickness(-6, 16, -6, 16) };
        var cpu = Obj(dados, "cpu");
        var mem = Obj(dados, "memoria");
        var gpus = Lista(dados, "gpus");
        var gpu = gpus.Count > 0 ? (Dictionary<string, object>)gpus[0] : null;
        Dictionary<string, object> c = null;
        foreach (Dictionary<string, object> v in Lista(dados, "volumes")) if (Txt(v, "letra") == Txt(dados, "sistema")) c = v;
        quatro.Children.Add(Ficha("microchip", "Processador", Curto(Txt(cpu, "nome")), Num(cpu, "nucleos") + " núcleos, " + Num(cpu, "threads") + " threads"));
        quatro.Children.Add(Ficha("display", "Placa de vídeo", Curto(Txt(gpu, "nome")), "driver " + Txt(gpu, "driver")));
        quatro.Children.Add(Ficha("memory", "Memória", Tamanho(Num(mem, "total") - Num(mem, "livre")) + " em uso", "de " + Tamanho(Num(mem, "total"))));
        quatro.Children.Add(Ficha("hard-drive", "Disco " + Txt(dados, "sistema"), Tamanho(Num(c, "livre")) + " livres", "de " + Tamanho(Num(c, "total"))));
        pagina.Children.Add(quatro);

        var lista = new StackPanel { Margin = new Thickness(24, 8, 24, 8) };
        var cab = new DockPanel();
        var desfazer = Botao("Desfazer alterações", false, () => Ir("restauracao"));
        desfazer.BorderThickness = new Thickness(0);
        DockPanel.SetDock(desfazer, Dock.Right);
        cab.Children.Add(desfazer);
        cab.Children.Add(Pos(T("Para resolver", 15, "txt", FontWeights.Bold), 0, 12, 0, 0));
        lista.Children.Add(cab);
        if (itens.Count == 0) { lista.Children.Add(Traco()); lista.Children.Add(Pos(T(ignoradas.Count == 0 ? "Nada por aqui. Pode fechar o programa." : "Você ignorou o resto. \"Analisar de novo\" mostra tudo outra vez.", 13, "sub"), 0, 16, 0, 12)); }
        foreach (var p in itens)
        {
            lista.Children.Add(Traco());
            var linha = new DockPanel { Margin = new Thickness(0, 7, 0, 7), MinHeight = 44 };
            var item = p;
            var executar = Botao(item.Botao, true, item.Clique);
            var ignorar = Botao("Ignorar", false, () => { ignoradas.Add(item.Id); Mostrar(); });
            var botoes = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(16, 0, 0, 0) };
            DockPanel.SetDock(botoes, Dock.Right);
            foreach (var bt in new[] { executar, ignorar })
            {
                var acao = bt == executar ? item.Botao : "Ignorar";
                bt.Width = 100;
                bt.Margin = new Thickness(bt == executar ? 0 : 8, 0, 0, 0);
                bt.Tag = "acao:" + acao + ":" + item.Id;
                System.Windows.Automation.AutomationProperties.SetName(bt, Idioma.Tr(acao) + ": " + Idioma.Tr(item.Titulo));
                botoes.Children.Add(bt);
            }
            linha.Children.Add(botoes);
            var ic = Icone(p.Icone, 16, null);
            ic.SetResourceReference(Shape.FillProperty, "alerta");
            ic.Margin = new Thickness(0, 0, 20, 0);
            DockPanel.SetDock(ic, Dock.Left);
            linha.Children.Add(ic);
            string desenho = p.Icone;
            linha.Background = Brushes.Transparent;
            linha.MouseEnter += (o, e) => Gesto(ic, desenho);
            var s = new StackPanel { VerticalAlignment = VerticalAlignment.Center };
            s.Children.Add(T(p.Titulo, 14, "txt", FontWeights.Bold));
            s.Children.Add(T(p.Detalhe, 12, "sub"));
            linha.Children.Add(s);
            lista.Children.Add(linha);
        }
        pagina.Children.Add(Cartao(lista, 20));
    }

    static string Curto(string nome)
    {
        foreach (var fora in new[] { "(R)", "(TM)", "AMD ", "Intel Core ", "NVIDIA ", "GeForce ", " Processor", " 8-Core", " 6-Core", " 12-Core", " 16-Core" })
            nome = nome.Replace(fora, "");
        int arroba = nome.IndexOf(" @", StringComparison.Ordinal);
        return (arroba > 0 ? nome.Substring(0, arroba) : nome).Trim();
    }

    static Border Ficha(string icone, string nome, string valor, string detalhe)
    {
        var s = new StackPanel { Margin = new Thickness(20, 16, 16, 16) };
        var cab = new StackPanel { Orientation = Orientation.Horizontal };
        var ic = Icone(icone, 15, null);
        ic.SetResourceReference(Shape.FillProperty, "sub");
        cab.Children.Add(ic);
        cab.Children.Add(Pos(T(nome, 12, "sub"), 8, 0, 0, 0));
        s.Children.Add(cab);
        var v = T(valor, 19, "txt", FontWeights.Bold);
        v.TextWrapping = TextWrapping.NoWrap;
        v.TextTrimming = TextTrimming.CharacterEllipsis;
        v.ToolTip = Idioma.Tr(valor);
        s.Children.Add(Pos(v, 0, 10, 0, 2));
        s.Children.Add(T(detalhe, 11, "sub"));
        var cartao = Pos(Cartao(s, 20), 6, 0, 6, 0);
        Levantar(cartao, ic, icone);
        return cartao;
    }

    static Border CartaoPonto()
    {
        var p = Obj(dados, "ponto");
        bool lido = Sim(p, "lido"), tem = lido && Num(p, "total") > 0;
        long dias = tem ? Num(p, "dias") : 0;
        var s = new StackPanel { Margin = new Thickness(24, 20, 24, 20) };
        s.Children.Add(T("Ponto de restauração", 14, "txt", FontWeights.Bold));

        // anel: quanto dos 7 dias já passou desde o último ponto
        var anel = new Grid { Width = 132, Height = 132, Margin = new Thickness(0, 10, 0, 8) };
        var trilho = new Ellipse { StrokeThickness = 12 };
        trilho.SetResourceReference(Shape.StrokeProperty, "linha");
        anel.Children.Add(trilho);
        double parte = tem ? Math.Min(dias, 7) / 7.0 : 0;
        if (parte >= 1)
        {
            var cheio = new Ellipse { StrokeThickness = 12 };
            cheio.SetResourceReference(Shape.StrokeProperty, "alerta");
            anel.Children.Add(cheio);
            anelNovo = cheio; anelComprimento = 2 * Math.PI * 60;
        }
        else if (parte > 0)
        {
            double ang = parte * 2 * Math.PI;
            var fig = new PathFigure { StartPoint = new Point(66, 6) };
            fig.Segments.Add(new ArcSegment(new Point(66 + 60 * Math.Sin(ang), 66 - 60 * Math.Cos(ang)), new Size(60, 60), 0, parte > 0.5, SweepDirection.Clockwise, true));
            var arco = new Path { Data = new PathGeometry(new[] { fig }), StrokeThickness = 12 };
            arco.SetResourceReference(Shape.StrokeProperty, "forte");
            anel.Children.Add(arco);
            anelNovo = arco; anelComprimento = parte * 2 * Math.PI * 60;
        }
        var meio = new StackPanel { VerticalAlignment = VerticalAlignment.Center, HorizontalAlignment = HorizontalAlignment.Center };
        var n = T(tem ? dias.ToString() : "?", 36, "txt", FontWeights.SemiBold);
        n.FontFamily = Numeros;
        n.HorizontalAlignment = HorizontalAlignment.Center;
        meio.Children.Add(n);
        var leg = T(tem ? (dias == 1 ? "dia atrás" : "dias atrás") : "sem dado", 11, "sub");
        leg.HorizontalAlignment = HorizontalAlignment.Center;
        meio.Children.Add(leg);
        anel.Children.Add(meio);
        if (ocupado == "ponto") Pulsar(trilho);
        s.Children.Add(anel);

        string frase = dados == null ? "Lendo"
            : !lido ? "Abra como administrador para ver."
            : tem ? "Último em " + Txt(p, "data").Split(' ')[0] + "."
            : "Nenhum ponto ainda.";
        var f = T(frase, 12, "sub");
        f.HorizontalAlignment = HorizontalAlignment.Center;
        s.Children.Add(Pos(f, 0, 0, 0, 10));
        var b = Botao(ocupado == "ponto" ? "Criando o ponto" : tem ? "Criar outro agora" : "Criar ponto agora", false, () => CriarPonto(false));
        b.IsEnabled = ocupado == null;
        b.Tag = "acao:ponto";
        s.Children.Add(b);
        return Cartao(s, 20);
    }

    // ---------- Meu PC ----------
    static List<KeyValuePair<string, List<string[]>>> Ficha()
    {
        var secoes = new List<KeyValuePair<string, List<string[]>>>();
        Func<string, List<string[]>> secao = nome => { var l = new List<string[]>(); secoes.Add(new KeyValuePair<string, List<string[]>>(nome, l)); return l; };
        var w = Obj(dados, "windows"); var cpu = Obj(dados, "cpu"); var placa = Obj(dados, "placa"); var mem = Obj(dados, "memoria");

        var s = secao("Sistema");
        s.Add(new[] { "Windows", Txt(w, "nome") });
        s.Add(new[] { "Edição", Txt(w, "edicao") });
        s.Add(new[] { "Instalado em", Txt(w, "instalado") });
        s = secao("Processador e placa");
        s.Add(new[] { "Processador", Txt(cpu, "nome") });
        s.Add(new[] { "Núcleos e threads", Num(cpu, "nucleos") + " e " + Num(cpu, "threads") });
        s.Add(new[] { "Placa-mãe", Txt(placa, "nome") });
        s.Add(new[] { "BIOS", Txt(placa, "bios") + "  " + Txt(placa, "biosData") });
        s = secao("Vídeo");
        foreach (Dictionary<string, object> g in Lista(dados, "gpus")) s.Add(new[] { Txt(g, "nome"), "driver " + Txt(g, "driver") });
        s = secao("Memória");
        s.Add(new[] { "Total visível", Tamanho(Num(mem, "total")) });
        foreach (Dictionary<string, object> p in Lista(mem, "pentes"))
            s.Add(new[] { Txt(p, "local"), Tamanho(Num(p, "bytes")) + (Num(p, "mhz") > 0 ? " a " + Num(p, "mhz") + " MHz" : "") + ". " + Txt(p, "modelo") });
        s = secao("Discos");
        foreach (Dictionary<string, object> d in Lista(dados, "discos"))
        {
            string saude = Txt(d, "saude") == "Healthy" ? "saudável" : Txt(d, "saude") == "Warning" ? "com aviso" : Txt(d, "saude") == "Unhealthy" ? "com defeito" : "sem informação";
            s.Add(new[] { Txt(d, "nome"), Tamanho(Num(d, "bytes")) + ", " + (Txt(d, "tipo") == "Unspecified" ? "" : Txt(d, "tipo") + " ") + Txt(d, "ligacao") + ", " + saude });
        }
        foreach (Dictionary<string, object> v in Lista(dados, "volumes"))
            s.Add(new[] { "Unidade " + Txt(v, "letra"), Tamanho(Num(v, "livre")) + " livres de " + Tamanho(Num(v, "total")) });
        s = secao("Som e rede");
        foreach (var x in Lista(dados, "sons")) s.Add(new[] { "Som", Convert.ToString(x) });
        foreach (var x in Lista(dados, "redes")) s.Add(new[] { "Rede", Convert.ToString(x) });
        s = secao("Aparelhos com erro");
        foreach (Dictionary<string, object> d in Lista(dados, "defeitos")) s.Add(new[] { Txt(d, "nome"), "código " + Num(d, "codigo") + " no Gerenciador de Dispositivos" });
        if (s.Count == 0) s.Add(new[] { "Nenhum", "O Windows não aponta erro em nenhum aparelho." });
        s = secao("Drivers instalados (sem os da Microsoft)");
        foreach (Dictionary<string, object> d in Lista(dados, "drivers"))
            s.Add(new[] { Txt(d, "nome"), Txt(d, "versao") + ", " + Txt(d, "fabricante") + (Txt(d, "data") == "" ? "" : ", " + Txt(d, "data")) });
        return secoes;
    }

    static void MeuPC()
    {
        if (dados == null) { pagina.Children.Add(T("Lendo o seu PC. Isso leva alguns segundos.", 13, "sub")); return; }
        var secoes = Ficha();
        var acoes = new StackPanel { Orientation = Orientation.Horizontal, Margin = new Thickness(0, 0, 0, 12) };
        acoes.Children.Add(Botao("Copiar tudo", true, () =>
        {
            var t = new StringBuilder(Idioma.Tr("Pack Windows, leitura de " + Txt(dados, "data")) + "\r\n");
            foreach (var sec in secoes)
            {
                t.Append("\r\n").Append(Idioma.Tr(sec.Key)).Append("\r\n");
                foreach (var l in sec.Value) t.Append("  ").Append(Idioma.Tr(l[0])).Append(": ").Append(Idioma.Tr(l[1])).Append("\r\n");
            }
            try { Clipboard.SetText(t.ToString()); aviso = "Copiado. Não vai número de série, IP nem chave do Windows."; }
            catch (Exception) { aviso = "Não consegui copiar. Tente de novo."; }
            Mostrar();
        }));
        var de_novo = Botao("Ler de novo", false, () => { aviso = ""; Analisar(); });
        de_novo.IsEnabled = ocupado == null;
        acoes.Children.Add(Pos(de_novo, 10, 0, 0, 0));
        pagina.Children.Add(acoes);

        foreach (var sec in secoes)
        {
            var s = new StackPanel { Margin = new Thickness(24, 18, 24, 10) };
            s.Children.Add(Pos(T(sec.Key, 15, "txt", FontWeights.Bold), 0, 0, 0, 8));
            foreach (var l in sec.Value)
            {
                s.Children.Add(Traco());
                var g = new Grid { Margin = new Thickness(0, 8, 0, 8) };
                g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(400) });
                g.ColumnDefinitions.Add(new ColumnDefinition());
                g.Children.Add(Pos(T(l[0], 13, "sub"), 0, 0, 16, 0));
                var v = T(l[1], 13, "txt", FontWeights.SemiBold);
                Grid.SetColumn(v, 1);
                g.Children.Add(v);
                s.Children.Add(g);
            }
            pagina.Children.Add(Pos(Cartao(s, 20), 0, 0, 0, 12));
        }
    }

    // ---------- Restauração ----------
    static void Restauracao()
    {
        var p = Obj(dados, "ponto");
        var topo = new Grid { Height = 286 };
        topo.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(340) });
        topo.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(16) });
        topo.ColumnDefinitions.Add(new ColumnDefinition());
        topo.Children.Add(CartaoPonto());
        var s = new StackPanel { Margin = new Thickness(28, 24, 28, 24) };
        s.Children.Add(T("Voltar o PC para antes", 18, "txt", FontWeights.Bold));
        s.Children.Add(Pos(T("A tela de restauração é a do próprio Windows. Ela mostra o que muda antes de você confirmar. Seus documentos ficam, mas programas instalados depois do ponto saem.", 13, "sub"), 0, 8, 0, 16));
        var abrir = Botao("Abrir a restauração do Windows", true, () =>
        {
            Registro.Programa("Abrindo a restauração do Windows.");
            try { Process.Start(System.IO.Path.Combine(Environment.SystemDirectory, "rstrui.exe")); }
            catch (Exception e) { aviso = "Não consegui abrir: " + e.Message; Mostrar(); }
        });
        abrir.HorizontalAlignment = HorizontalAlignment.Left;
        s.Children.Add(abrir);
        s.Children.Add(Pos(T("O ponto só é criado quando você clica. O programa nunca apaga pontos.", 12, "sub"), 0, 16, 0, 0));
        var caixa = Cartao(s, 20);
        Grid.SetColumn(caixa, 2);
        topo.Children.Add(caixa);
        pagina.Children.Add(topo);

        var lista = new StackPanel { Margin = new Thickness(24, 18, 24, 10) };
        lista.Children.Add(Pos(T("Pontos neste PC", 15, "txt", FontWeights.Bold), 0, 0, 0, 8));
        var pontos = Lista(p, "lista");
        if (pontos.Count == 0)
        {
            lista.Children.Add(Traco());
            lista.Children.Add(Pos(T(Sim(p, "lido") ? "Nenhum ponto ainda. Crie o primeiro no botão ao lado." : "A lista só aparece com o programa aberto como administrador.", 13, "sub"), 0, 12, 0, 8));
        }
        foreach (Dictionary<string, object> x in pontos)
        {
            lista.Children.Add(Traco());
            var linha = new DockPanel { Margin = new Thickness(0, 10, 0, 10) };
            var d = T(Txt(x, "data"), 13, "sub");
            DockPanel.SetDock(d, Dock.Right);
            linha.Children.Add(d);
            linha.Children.Add(T(Txt(x, "nome"), 13, "txt", FontWeights.SemiBold));
            lista.Children.Add(linha);
        }
        pagina.Children.Add(Pos(Cartao(lista, 20), 0, 16, 0, 0));
    }

    // ---------- categorias ainda não migradas ----------
    static void EmBreve()
    {
        var s = new StackPanel { Margin = new Thickness(32, 28, 32, 28) };
        s.Children.Add(T("Esta parte ainda não está no programa", 18, "txt", FontWeights.Bold));
        s.Children.Add(Pos(T("Baixe a versão mais nova em github.com/devchell/pack-windows/releases.", 13, "sub"), 0, 8, 0, 0));
        pagina.Children.Add(Cartao(s, 20));
    }
}
