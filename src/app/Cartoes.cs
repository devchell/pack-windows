// Desenha o que o script escreve: cartões no lugar do texto de console.
using System;
using System.Collections.Generic;
using System.Text;
using System.Text.RegularExpressions;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Documents;
using System.Windows.Media;

static partial class Programa
{
    static readonly FontFamily Corpo = new FontFamily("Segoe UI Variable Text, Segoe UI");

    static TextBlock Texto(string texto, double tam, string cor)
    {
        var t = T(texto, tam, cor);
        t.FontFamily = Corpo;
        t.LineHeight = Math.Round(tam * 1.5);
        return t;
    }

    static TextBlock Cabeca(string texto, double tam, string cor)
    {
        var t = T(texto, tam, cor, FontWeights.SemiBold);
        t.FontFamily = Numeros;
        return t;
    }

    static Border Caixa(UIElement filho, string fundo, double esq)
    {
        var b = new Border { CornerRadius = new CornerRadius(10), Padding = new Thickness(16, 12, 16, 12), Child = filho, Margin = new Thickness(esq, 4, 0, 4) };
        b.SetResourceReference(Border.BackgroundProperty, fundo);
        return b;
    }

    static FrameworkElement DesenharLinha(List<Trecho> linha)
    {
        if (linha.Count == 1 && linha[0].Cor.StartsWith("#"))
        {
            var c = linha[0].Texto.Split('\u001f');
            if (linha[0].Cor == "#ficha") return Ficha(c);
            if (linha[0].Cor == "#achado") return Achado(c);
            return Campo(c[0], c[1], c[2]);
        }

        var tudo = TextoDe(linha);
        var limpo = tudo.Trim();
        if (limpo.Length == 0) return new Border { Height = 8 };
        if (limpo.Trim('─', '-', '=', '━').Length == 0) return Pos(Traco(), 0, 8, 0, 8);
        if (linha.Count == 1 && linha[0].Cor == "Fraco" && limpo.StartsWith("> ")) return Escolha(limpo.Substring(2));

        var recuo = Math.Max(0, tudo.Length - tudo.TrimStart().Length - 2) * 6.0;

        // Dois espaços ou mais separam colunas; a cor de cada pedaço se mantém.
        var colunas = new List<List<Trecho>> { new List<Trecho>() };
        foreach (var p in linha)
        {
            var pedacos = Regex.Split(p.Texto, @"(\s{2,})");
            for (int i = 0; i < pedacos.Length; i++)
            {
                if (i % 2 == 1) { if (colunas[colunas.Count - 1].Count > 0) colunas.Add(new List<Trecho>()); }
                else if (pedacos[i].Trim().Length > 0) colunas[colunas.Count - 1].Add(new Trecho { Texto = pedacos[i], Cor = p.Cor });
            }
        }
        if (colunas[colunas.Count - 1].Count == 0) colunas.RemoveAt(colunas.Count - 1);

        if (colunas.Count >= 2)
        {
            var grade = new Grid { Margin = new Thickness(recuo, 3, 0, 3) };
            for (int i = 0; i < colunas.Count; i++)
            {
                var largura = i > 0 ? new GridLength(1, GridUnitType.Star)
                    : colunas.Count == 2 ? new GridLength(200) : new GridLength(2, GridUnitType.Star);
                grade.ColumnDefinitions.Add(new ColumnDefinition { Width = largura });
                var celula = Corrido(colunas[i]);
                celula.Margin = new Thickness(0, 0, 12, 0);
                Grid.SetColumn(celula, i);
                grade.Children.Add(celula);
            }
            return grade;
        }

        var cor = linha[0].Cor;
        if (cor == "Destaque") return Pos(Cabeca(limpo, 16, "forte"), recuo, 8, 0, 4);
        if (cor == "Ruim" || cor == "Atencao")
        {
            var aviso = Caixa(Texto(limpo, 14, "txt"), "win", recuo);
            aviso.BorderThickness = new Thickness(3, 0, 0, 0);
            aviso.BorderBrush = Tinta(cor);
            return aviso;
        }
        var t = Corrido(colunas[0]);
        t.Margin = new Thickness(recuo, 2, 0, 2);
        return t;
    }

    static TextBlock Corrido(List<Trecho> trechos)
    {
        var t = new TextBlock { FontFamily = Corpo, FontSize = 14, LineHeight = 21, TextWrapping = TextWrapping.Wrap };
        foreach (var p in trechos)
        {
            var r = new Run(Idioma.Tr(p.Texto));
            var fixa = Tinta(p.Cor);
            if (fixa != null) r.Foreground = fixa;
            else r.SetResourceReference(TextElement.ForegroundProperty, p.Cor == "Fraco" ? "sub" : p.Cor == "Destaque" ? "forte" : "txt");
            t.Inlines.Add(r);
        }
        return t;
    }

    static FrameworkElement Escolha(string escolha)
    {
        var t = Texto("Você escolheu: " + escolha, 13, "sub");
        var caixa = Caixa(t, "win", 0);
        caixa.Padding = new Thickness(12, 6, 12, 6);
        caixa.HorizontalAlignment = HorizontalAlignment.Right;
        return caixa;
    }

    static FrameworkElement Campo(string rotulo, string valor, string cor)
    {
        var p = new StackPanel { Margin = new Thickness(0, 4, 0, 4) };
        if (rotulo.Length > 0) p.Children.Add(Cabeca(rotulo, 13, "sub"));
        var v = Texto(valor, 14, "txt");
        var fixa = Tinta(cor);
        if (fixa != null) v.Foreground = fixa;
        p.Children.Add(v);
        return p;
    }

    // título, o que faz, prós, contras, impacto, risco, tem volta
    static FrameworkElement Ficha(string[] c)
    {
        var p = new StackPanel { Margin = new Thickness(0, 0, 0, 8) };
        p.Children.Add(Cabeca(c[0], 21, "forte"));
        p.Children.Add(Pos(Texto(c[1], 14, "txt"), 0, 6, 0, 10));

        var lados = new Grid();
        lados.ColumnDefinitions.Add(new ColumnDefinition());
        lados.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(8) });
        lados.ColumnDefinitions.Add(new ColumnDefinition());
        var bom = Caixa(Campo("O que melhora", c[2], "Texto"), "win", 0);
        var ruim = Caixa(Campo("Ponto de atenção", c[3], "Texto"), "win", 0);
        bom.BorderThickness = ruim.BorderThickness = new Thickness(0, 3, 0, 0);
        bom.BorderBrush = Tinta("Bom");
        ruim.BorderBrush = Tinta("Atencao");
        Grid.SetColumn(ruim, 2);
        lados.Children.Add(bom);
        lados.Children.Add(ruim);
        p.Children.Add(lados);

        var alerta = Regex.IsMatch(c[5], "^(Médio|Alto)", RegexOptions.IgnoreCase) ? "Atencao" : "Texto";
        p.Children.Add(Pos(Linha("No dia a dia", c[4], "Texto"), 0, 8, 0, 0));
        p.Children.Add(Linha("Risco", c[5], alerta));
        p.Children.Add(Linha("Dá para desfazer?", c[6], "Texto"));
        return p;
    }

    static FrameworkElement Linha(string rotulo, string valor, string cor)
    {
        var g = new Grid { Margin = new Thickness(0, 4, 0, 4) };
        g.ColumnDefinitions.Add(new ColumnDefinition { Width = new GridLength(160) });
        g.ColumnDefinitions.Add(new ColumnDefinition());
        g.Children.Add(Cabeca(rotulo, 13, "sub"));
        var v = Texto(valor, 14, "txt");
        var fixa = Tinta(cor);
        if (fixa != null) v.Foreground = fixa;
        Grid.SetColumn(v, 1);
        g.Children.Add(v);
        return g;
    }

    // nível, título, o que fazer, detalhes...
    static FrameworkElement Achado(string[] c)
    {
        var nivel = int.Parse(c[0]);
        var selo = nivel >= 3 ? "Grave" : nivel == 2 ? "Atenção" : nivel == 1 ? "Aviso" : nivel == 0 ? "Tudo certo" : "Não testado";
        var tinta = Tinta(nivel >= 3 ? "Ruim" : nivel == 2 ? "Atencao" : nivel == 0 ? "Bom" : "");

        var nome = Cabeca(selo, 12, "sub");
        if (tinta != null) nome.Foreground = tinta;
        var p = new StackPanel();
        p.Children.Add(nome);
        p.Children.Add(Pos(Cabeca(c[1], 15.5, "forte"), 0, 2, 0, 0));
        for (int i = 3; i < c.Length; i++) p.Children.Add(Pos(Texto(c[i], 13, "sub"), 0, 2, 0, 0));
        if (c[2].Length > 0)
        {
            p.Children.Add(Pos(Cabeca("O que fazer", 13, "sub"), 0, 8, 0, 0));
            p.Children.Add(Texto(c[2], 14, "txt"));
        }
        var copiar = CopiarErro(c);
        if (copiar != null) p.Children.Add(Pos(copiar, 0, 10, 0, 0));
        var caixa = Caixa(p, "win", 0);
        caixa.BorderThickness = new Thickness(3, 0, 0, 0);
        if (tinta != null) caixa.BorderBrush = tinta;
        else caixa.SetResourceReference(Border.BorderBrushProperty, "linha");
        return caixa;
    }

    // Só cartão de erro tem o botão. O detalhe já chega do script sem usuário, PC e IP.
    static Button CopiarErro(string[] c)
    {
        const string marca = "Detalhe técnico (PW-";
        var codigo = "";
        var texto = new StringBuilder(Idioma.Tr(c[1]));
        for (int i = 3; i < c.Length; i++)
        {
            texto.AppendLine().Append(Idioma.Tr(c[i]));
            if (c[i].StartsWith(marca)) codigo = "pw-" + c[i].Substring(marca.Length, c[i].IndexOf(')') - marca.Length).ToLowerInvariant();
        }
        if (codigo.Length == 0) return null;
        texto.AppendLine().Append(Idioma.Tr("O que fazer")).Append(": ").Append(Idioma.Tr(c[2]));
        texto.AppendLine().Append(Idioma.Tr("FAQ: https://github.com/devchell/pack-windows/blob/main/docs/FAQ.md#")).Append(codigo);

        Button b = null;
        b = Botao("Copiar erro", false, () =>
        {
            try { Clipboard.SetText(texto.ToString()); b.Content = Idioma.Tr("Copiado"); }
            catch (Exception e) { b.Content = Idioma.Tr("Não deu para copiar"); Registro.Erro("Copiar erro: " + e.Message); }
        });
        b.HorizontalAlignment = HorizontalAlignment.Left;
        return b;
    }

    // Pergunta de sim ou não e de continuar: botões lado a lado, o principal preenchido.
    static FrameworkElement Decisao(string pergunta, params Button[] botoes)
    {
        var p = new StackPanel();
        if (pergunta.Length > 0) p.Children.Add(Pos(Cabeca(pergunta, 18, "forte"), 0, 0, 0, 14));
        var fila = new WrapPanel();
        foreach (var b in botoes) fila.Children.Add(b);
        p.Children.Add(fila);
        var cartao = Cartao(p, 16);
        cartao.Padding = new Thickness(24, 18, 14, 10);
        return cartao;
    }

    static Button Escolher(string nome, bool cheio, Action clique)
    {
        var b = Botao(nome, cheio, clique);
        var icone = Icone(IconeDaOpcao(nome), 14, null);
        icone.SetResourceReference(System.Windows.Shapes.Shape.FillProperty, cheio ? "sforte" : "txt");
        var miolo = new StackPanel { Orientation = Orientation.Horizontal };
        miolo.Children.Add(Pos(icone, 0, 0, 10, 0));
        miolo.Children.Add(new TextBlock { Text = Idioma.Tr(nome), FontFamily = Numeros, FontSize = 16, VerticalAlignment = VerticalAlignment.Center });
        b.Content = miolo;
        b.MinWidth = 150; b.Height = 48;
        b.Margin = new Thickness(0, 0, 10, 8);
        System.Windows.Automation.AutomationProperties.SetName(b, Idioma.Tr(nome));
        return b;
    }
}
