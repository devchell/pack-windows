// Movimento do programa. O quanto se mexe depende do nível escolhido em Efeitos.cs.
using System;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;
using System.Windows.Media.Animation;
using System.Windows.Threading;
using Path = System.Windows.Shapes.Path;

static partial class Programa
{
    static readonly IEasingFunction Suave = new CubicEase { EasingMode = EasingMode.EaseOut };

    // O Stretch.Uniform desenha o ícone no canto da caixa; o giro tem de sair do meio do desenho.
    static Point Centro(FrameworkElement e)
    {
        var p = e as Path;
        if (p == null || p.Data == null || p.Stretch != Stretch.Uniform) return new Point(0.5, 0.5);
        var b = p.Data.Bounds;
        double s = Math.Min(p.Width / b.Width, p.Height / b.Height);
        return new Point(b.Width * s / 2 / p.Width, b.Height * s / 2 / p.Height);
    }

    // [0] escala, [1] giro, [2] deslocamento
    static TransformGroup Grupo(FrameworkElement e)
    {
        var g = e.RenderTransform as TransformGroup;
        if (g != null && !g.IsFrozen) return g;
        g = new TransformGroup();
        g.Children.Add(new ScaleTransform(1, 1));
        g.Children.Add(new RotateTransform());
        g.Children.Add(new TranslateTransform());
        e.RenderTransformOrigin = Centro(e);
        e.RenderTransform = g;
        return g;
    }

    static void Levar(Animatable alvo, DependencyProperty p, double para, int ms)
    {
        alvo.BeginAnimation(p, new DoubleAnimation(para, TimeSpan.FromMilliseconds(ms)) { EasingFunction = Suave });
    }

    static void Escalar(FrameworkElement e, double para, int ms)
    {
        var s = (ScaleTransform)Grupo(e).Children[0];
        Levar(s, ScaleTransform.ScaleXProperty, para, ms);
        Levar(s, ScaleTransform.ScaleYProperty, para, ms);
    }

    // parte de "de" e chega em "ate" depois de esperar um pouco
    static DoubleAnimationUsingKeyFrames Chegada(double de, double ate, int espera, int ms, IEasingFunction curva)
    {
        var a = new DoubleAnimationUsingKeyFrames { FillBehavior = FillBehavior.Stop };
        a.KeyFrames.Add(new DiscreteDoubleKeyFrame(de, KeyTime.FromTimeSpan(TimeSpan.Zero)));
        a.KeyFrames.Add(new DiscreteDoubleKeyFrame(de, KeyTime.FromTimeSpan(TimeSpan.FromMilliseconds(espera))));
        a.KeyFrames.Add(new EasingDoubleKeyFrame(ate, KeyTime.FromTimeSpan(TimeSpan.FromMilliseconds(espera + ms)), curva));
        return a;
    }

    static void Entrar(FrameworkElement e, double dx, double dy, int espera)
    {
        if (!Movimento) return;
        if (!Completo) { dx = 0; dy = 0; espera = 0; }
        var t = (TranslateTransform)Grupo(e).Children[2];
        e.BeginAnimation(UIElement.OpacityProperty, Chegada(0, e.Opacity, espera, 300, Suave));
        t.BeginAnimation(TranslateTransform.XProperty, Chegada(dx, 0, espera, 380, Suave));
        t.BeginAnimation(TranslateTransform.YProperty, Chegada(dy, 0, espera, 380, Suave));
    }

    static void Piscar(FrameworkElement e, double de, int ms)
    {
        if (Movimento) e.BeginAnimation(UIElement.OpacityProperty, Chegada(de, 1, 0, ms, Suave));
    }

    static DoubleAnimationUsingKeyFrames Passos(int ms, params double[] valores)
    {
        var a = new DoubleAnimationUsingKeyFrames { FillBehavior = FillBehavior.Stop };
        var curva = new SineEase { EasingMode = EasingMode.EaseInOut };
        // gesto que volta ao começo parte de onde o ícone está, para não dar salto
        int primeiro = valores[0] == valores[valores.Length - 1] ? 1 : 0;
        for (int i = primeiro; i < valores.Length; i++)
            a.KeyFrames.Add(new EasingDoubleKeyFrame(valores[i], KeyTime.FromTimeSpan(TimeSpan.FromMilliseconds(ms * i / (valores.Length - 1.0))), curva));
        return a;
    }

    // o sol ou a lua entra com um quarto de volta curto
    static void Girar(Button b)
    {
        if (!Completo) return;
        var giro = (RotateTransform)Grupo((FrameworkElement)b.Content).Children[1];
        giro.BeginAnimation(RotateTransform.AngleProperty, new DoubleAnimation(-90, 0, TimeSpan.FromMilliseconds(250)) { EasingFunction = new CubicEase { EasingMode = EasingMode.EaseOut } });
    }

    // um gesto por ícone, ligado ao que ele representa
    static void Gesto(Path icone, string nome)
    {
        if (!Completo || icone == null) return;
        var g = Grupo(icone);
        var escala = (ScaleTransform)g.Children[0];
        var giro = (RotateTransform)g.Children[1];
        var passo = (TranslateTransform)g.Children[2];
        DoubleAnimationUsingKeyFrames a = null;

        if (nome == "wrench") a = Passos(700, 0, -14, 8, 0);
        else if (nome == "broom") a = Passos(700, 0, 10, -7, 0);
        else if (nome == "gauge-high") a = Passos(700, 0, -10, 12, 0);
        else if (nome == "clock-rotate-left") a = Passos(900, 0, -360);
        if (a != null) { giro.BeginAnimation(RotateTransform.AngleProperty, a); return; }

        if (nome == "rocket")
        {
            passo.BeginAnimation(TranslateTransform.XProperty, Passos(600, 0, 2, 0));
            passo.BeginAnimation(TranslateTransform.YProperty, Passos(600, 0, -2, 0));
        }
        else if (nome == "magnifying-glass")
            passo.BeginAnimation(TranslateTransform.XProperty, Passos(800, 0, 2, -2, 0));
        else if (nome == "house" || nome == "box-open" || nome == "network-wired" || nome == "hard-drive")
            passo.BeginAnimation(TranslateTransform.YProperty, Passos(500, 0, -2, 0));
        else
        {
            var bate = Passos(500, 1, 1.1, 1);
            escala.BeginAnimation(ScaleTransform.ScaleXProperty, bate);
            escala.BeginAnimation(ScaleTransform.ScaleYProperty, bate);
        }
    }

    // vaivém contínuo da lupa durante a análise: seno, começa e termina no repouso
    static void EmEspera(Path icone)
    {
        if (!Movimento) return;
        var x = new DoubleAnimation(-2, 2, TimeSpan.FromMilliseconds(700)) { AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever, EasingFunction = new SineEase { EasingMode = EasingMode.EaseInOut }, BeginTime = TimeSpan.FromMilliseconds(-350) };
        ((TranslateTransform)Grupo(icone).Children[2]).BeginAnimation(TranslateTransform.XProperty, x);
    }

    static void Pulsar(UIElement e)
    {
        if (Movimento) e.BeginAnimation(UIElement.OpacityProperty, new DoubleAnimation(1, 0.35, TimeSpan.FromMilliseconds(800)) { AutoReverse = true, RepeatBehavior = RepeatBehavior.Forever });
    }

    // cartão sobe um pouco com o mouse em cima
    static void Levantar(FrameworkElement cartao, Path icone, string nome)
    {
        cartao.MouseEnter += (o, e) =>
        {
            if (!Completo) return;
            Levar((TranslateTransform)Grupo(cartao).Children[2], TranslateTransform.YProperty, -3, 180);
            Gesto(icone, nome);
        };
        cartao.MouseLeave += (o, e) =>
        {
            if (Movimento) Levar((TranslateTransform)Grupo(cartao).Children[2], TranslateTransform.YProperty, 0, 220);
        };
    }

    // o anel do ponto de restauração se desenha; raio e espessura em pixels
    static void Desenhar(System.Windows.Shapes.Shape forma, double comprimento, double espessura)
    {
        if (!Completo) return;
        double n = comprimento / espessura;
        forma.StrokeDashArray = new DoubleCollection { n, n * 3 };
        forma.BeginAnimation(System.Windows.Shapes.Shape.StrokeDashOffsetProperty, new DoubleAnimation(n, 0, TimeSpan.FromMilliseconds(900)) { EasingFunction = Suave });
    }

    // todo botão cresce com o mouse e afunda no clique
    static void AnimarBotoes()
    {
        EventManager.RegisterClassHandler(typeof(Button), UIElement.MouseEnterEvent, new MouseEventHandler((o, e) => { if (Movimento) Escalar((Button)o, 1.02, 160); }));
        EventManager.RegisterClassHandler(typeof(Button), UIElement.MouseLeaveEvent, new MouseEventHandler((o, e) => { if (Movimento) Escalar((Button)o, 1, 180); }));
        EventManager.RegisterClassHandler(typeof(Button), UIElement.PreviewMouseLeftButtonDownEvent, new MouseButtonEventHandler((o, e) => { if (Movimento) Escalar((Button)o, 0.96, 90); }));
        EventManager.RegisterClassHandler(typeof(Button), UIElement.PreviewMouseLeftButtonUpEvent, new MouseButtonEventHandler((o, e) => { if (Movimento) Escalar((Button)o, 1.02, 160); }));
    }
}
