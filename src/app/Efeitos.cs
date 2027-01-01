// Quanto a janela se mexe: o programa escolhe pelo PC, e o botão do topo troca na mão.
// Também ficam aqui as animações de minimizar, voltar e tela cheia.
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Animation;

static partial class Programa
{
    static readonly string[] Escolhas = { "auto", "completo", "leve", "desligado" };
    static string efeitos = "auto";
    static bool animandoJanela;
    static bool estavaMinimizada;

    // nível em uso: 0 desligado, 1 leve, 2 completo
    static int Nivel
    {
        get
        {
            if (efeitos == "completo") return 2;
            if (efeitos == "leve") return 1;
            if (efeitos == "desligado") return 0;
            if (!SystemParameters.ClientAreaAnimation) return 0;
            return Limites().Count > 0 ? 1 : 2;
        }
    }

    static bool Movimento { get { return Nivel > 0; } }
    static bool Completo { get { return Nivel == 2; } }

    // sombra não é movimento: num PC que dá conta, ela fica mesmo com as animações desligadas
    static bool Sombras { get { return Completo || (Nivel == 0 && Limites().Count == 0); } }

    [StructLayout(LayoutKind.Sequential)]
    struct Memoria { public uint Tamanho, Carga; public ulong Total, Livre, TotalPagina, LivrePagina, TotalVirtual, LivreVirtual, Extra; }

    [StructLayout(LayoutKind.Sequential)]
    struct Energia { public byte Tomada, Bateria, Porcento, Economia; public int Resta, Cheia; }

    [DllImport("kernel32.dll")]
    static extern bool GlobalMemoryStatusEx(ref Memoria m);

    [DllImport("kernel32.dll")]
    static extern bool GetSystemPowerStatus(out Energia e);

    // o que no PC pede menos efeito
    static List<string> Limites()
    {
        var motivos = new List<string>();
        if ((RenderCapability.Tier >> 16) < 2) motivos.Add("a placa de vídeo não acelera a janela");
        if (Environment.ProcessorCount <= 4) motivos.Add("o processador tem 4 núcleos ou menos");
        var m = new Memoria { Tamanho = (uint)Marshal.SizeOf(typeof(Memoria)) };
        if (GlobalMemoryStatusEx(ref m) && m.Total < 7UL * 1024 * 1024 * 1024) motivos.Add("o PC tem pouca memória");
        if (SystemParameters.IsRemoteSession) motivos.Add("o PC está em acesso remoto");
        Energia e;
        if (GetSystemPowerStatus(out e) && e.Economia == 1) motivos.Add("a economia de bateria está ligada");
        return motivos;
    }

    static void AtualizarEfeitos()
    {
        string[] nomes = { "desligados", "leves", "completos" };
        var botao = (Button)janela.FindName("Efeitos");
        string texto = efeitos == "auto" ? "Efeitos: auto" : "Efeitos: " + nomes[Nivel];
        string porque;
        if (efeitos != "auto") porque = "Escolhido por você.";
        else if (!SystemParameters.ClientAreaAnimation) porque = "O Windows está com as animações desligadas, então ficaram desligados.";
        else
        {
            var limites = Limites();
            porque = limites.Count == 0 ? "Seu PC dá conta, então ficaram completos." : "Ficaram leves porque " + string.Join(Idioma.Tr(" e "), limites.ConvertAll<string>(Idioma.Tr).ToArray()) + ".";
        }
        botao.Content = Idioma.Tr(texto);
        botao.ToolTip = Idioma.Tr(porque + " Clique para trocar.");
        System.Windows.Automation.AutomationProperties.SetName(botao, Idioma.Tr(texto + ". " + porque));
    }

    static void TrocarEfeitos()
    {
        efeitos = Escolhas[(Array.IndexOf(Escolhas, efeitos) + 1) % Escolhas.Length];
        Gravar("efeitos.txt", efeitos);
        AtualizarEfeitos();
        Ajustar();
        Mostrar();
    }

    static void EscolherEfeitos(string novo)
    {
        efeitos = novo;
        Gravar("efeitos.txt", efeitos);
        AtualizarEfeitos();
        Ajustar();
        Mostrar();
    }

    static void PrepararJanela()
    {
        ((Button)janela.FindName("Efeitos")).Click += (o, e) => TrocarEfeitos();
        AtualizarEfeitos();

        // o clique no ícone da barra de tarefas também passa pela animação
        janela.SourceInitialized += (o, e) => HwndSource.FromHwnd(new WindowInteropHelper(janela).Handle).AddHook(Mensagem);
        janela.StateChanged += (o, e) =>
        {
            if (janela.WindowState == WindowState.Minimized) estavaMinimizada = true;
            else if (estavaMinimizada) { estavaMinimizada = false; Voltar(); }
        };
    }

    static IntPtr Mensagem(IntPtr h, int msg, IntPtr w, IntPtr l, ref bool tratada)
    {
        // WM_SYSCOMMAND com SC_MINIMIZE
        if (msg == 0x0112 && (w.ToInt64() & 0xFFF0) == 0xF020 && Movimento) { tratada = true; Minimizar(); }
        return IntPtr.Zero;
    }

    static FrameworkElement Cena { get { return (FrameworkElement)janela.Content; } }

    // cada quadro é: largura, altura, x, y, opacidade
    static void Mover(Point origem, double[] de, double[] para, int ms, IEasingFunction curva, Action fim)
    {
        var cena = Cena;
        var g = Grupo(cena);
        cena.RenderTransformOrigin = origem;
        var tempo = TimeSpan.FromMilliseconds(ms);

        var opaco = new DoubleAnimation(de[4], para[4], tempo) { EasingFunction = Suave };
        opaco.Completed += (o, e) => fim();
        ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleXProperty, new DoubleAnimation(de[0], para[0], tempo) { EasingFunction = curva });
        ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleYProperty, new DoubleAnimation(de[1], para[1], tempo) { EasingFunction = curva });
        ((TranslateTransform)g.Children[2]).BeginAnimation(TranslateTransform.XProperty, new DoubleAnimation(de[2], para[2], tempo) { EasingFunction = curva });
        ((TranslateTransform)g.Children[2]).BeginAnimation(TranslateTransform.YProperty, new DoubleAnimation(de[3], para[3], tempo) { EasingFunction = curva });
        cena.BeginAnimation(UIElement.OpacityProperty, opaco);
    }

    static void Soltar()
    {
        var cena = Cena;
        var g = Grupo(cena);
        ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleXProperty, null);
        ((ScaleTransform)g.Children[0]).BeginAnimation(ScaleTransform.ScaleYProperty, null);
        ((TranslateTransform)g.Children[2]).BeginAnimation(TranslateTransform.XProperty, null);
        ((TranslateTransform)g.Children[2]).BeginAnimation(TranslateTransform.YProperty, null);
        cena.BeginAnimation(UIElement.OpacityProperty, null);
    }

    static double[] Quadro(double largura, double altura, double x, double y, double opacidade)
    {
        return new[] { largura, altura, x, y, opacidade };
    }

    static readonly double[] Inteira = { 1, 1, 0, 0, 1 };

    // forma da janela guardada na barra de tarefas. No leve, ela só some.
    static double[] Guardada { get { return Completo ? Quadro(0.3, 0.12, 0, 0, 0) : Quadro(1, 1, 0, 0, 0); } }

    static void Minimizar()
    {
        if (animandoJanela) return;
        if (!Movimento) { janela.WindowState = WindowState.Minimized; return; }
        animandoJanela = true;
        // o último quadro fica preso, para a volta não piscar a janela inteira antes de começar
        Mover(new Point(0.5, 1), Inteira, Guardada, Completo ? 280 : 160, new CubicEase { EasingMode = EasingMode.EaseIn },
            () => { animandoJanela = false; janela.WindowState = WindowState.Minimized; });
    }

    static void Voltar()
    {
        if (!Movimento) { Soltar(); return; }
        animandoJanela = true;
        IEasingFunction curva = Completo ? new BackEase { Amplitude = 0.25, EasingMode = EasingMode.EaseOut } : Suave;
        Mover(new Point(0.5, 1), Guardada, Inteira, Completo ? 400 : 180, curva, () => { animandoJanela = false; Soltar(); });
    }

    // Leva a janela até "para". No completo, o desenho estica de um tamanho ao outro.
    static void Redimensionar(Rect para)
    {
        var de = new Rect(janela.Left, janela.Top, janela.Width, janela.Height);
        Action trocar = () => { Ocupar(para); Ajustar(); };
        if (!Completo) { trocar(); Piscar((Grid)janela.FindName("Raiz"), 0.2, 260); return; }

        animandoJanela = true;
        var curva = new CubicEase { EasingMode = EasingMode.EaseInOut };
        // a animação sempre roda dentro da janela maior, senão o desenho sai cortado
        if (para.Width * para.Height > de.Width * de.Height)
        {
            trocar();
            Mover(new Point(0, 0), Quadro(de.Width / para.Width, de.Height / para.Height, de.Left - para.Left, de.Top - para.Top, 0.7), Inteira, 420, curva,
                () => { animandoJanela = false; Soltar(); });
        }
        else
        {
            Mover(new Point(0, 0), Inteira, Quadro(para.Width / de.Width, para.Height / de.Height, para.Left - de.Left, para.Top - de.Top, 0.7), 360, curva,
                () => { animandoJanela = false; Soltar(); trocar(); Piscar((Grid)janela.FindName("Raiz"), 0.7, 220); });
        }
    }
}
