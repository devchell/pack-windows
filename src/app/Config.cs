// Página de Configurações: aparência, relatórios, registro e sobre.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Media;

static partial class Programa
{
    static string resultadoExportar = "";

    static void Config()
    {
        var tema = Bloco("Tema", "Sistema acompanha o tema do Windows.");
        var linha = Fileira(tema);
        foreach (var m in Modos) { string id = m[0]; Chave(linha, "tema", id, m[1], modo == id, () => EscolherModo(id)); }

        var mov = Bloco("Efeitos e animações", "No automático, o programa escolhe conforme o PC.");
        linha = Fileira(mov);
        string[] nomes = { "Automático", "Completos", "Leves", "Desligados" };
        for (int i = 0; i < Escolhas.Length; i++) { string id = Escolhas[i]; Chave(linha, "efeitos", id, nomes[i], efeitos == id, () => EscolherEfeitos(id)); }

        var tela = Bloco("Janela", "F11 também liga e desliga a tela cheia.");
        linha = Fileira(tela);
        Chave(linha, "menu", "aberto", "Menu aberto", !recolhida, () => { if (recolhida) Recolher(); });
        Chave(linha, "menu", "recolhido", "Menu recolhido", recolhida, () => { if (!recolhida) Recolher(); });
        Chave(linha, "tela", "cheia", "Alternar tela cheia", false, TelaCheia);

        var lingua = Bloco("Idioma", "Muda o texto do programa na hora.");
        linha = Fileira(lingua);
        Chave(linha, "idioma", "pt", "Português", !Idioma.Ingles, () => EscolherIdioma(false));
        Chave(linha, "idioma", "en", "English", Idioma.Ingles, () => EscolherIdioma(true));

        var rel = Bloco("Relatórios e registros", "O programa anota sozinho tudo o que você clica e tudo o que ele faz. Os registros ficam guardados por 30 dias.");
        rel.Children.Add(Pos(T("O pacote junta relatórios e registros num arquivo .zip. Ele leva o nome do PC e caminhos com o seu usuário. Confira antes de mandar para alguém.", 13, "sub"), 0, 0, 0, 10));
        rel.Children.Add(Pos(T("Salvar em: " + PastaExportar(), 13, "txt", FontWeights.SemiBold), 0, 0, 0, 10));
        linha = Fileira(rel);
        Chave(linha, "rel", "exportar", "Exportar pacote", true, Exportar);
        Chave(linha, "rel", "pasta", "Escolher pasta", false, EscolherPasta);
        Chave(linha, "rel", "logs", "Abrir registros", false, () => AbrirPasta(Registro.Pasta));
        Chave(linha, "rel", "relatorios", "Abrir relatórios", false, () => AbrirPasta(Path.Combine(PastaComum(), "relatorios")));
        if (resultadoExportar.Length > 0)
        {
            var t = T(resultadoExportar, 13, "txt");
            System.Windows.Automation.AutomationProperties.SetLiveSetting(t, System.Windows.Automation.AutomationLiveSetting.Polite);
            rel.Children.Add(t);
        }

        var ig = Bloco("Pendências ignoradas", ignoradas.Count == 0 ? "Nenhuma pendência ignorada." : ignoradas.Count + " escondida(s) no Início.");
        if (ignoradas.Count > 0) Chave(Fileira(ig), "ignoradas", "voltar", "Mostrar de novo", false, () => { ignoradas.Clear(); Mostrar(); });

        var build = Microsoft.Win32.Registry.GetValue(@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild", "?");
        Bloco("Sobre", "Pack Windows " + Assembly.GetExecutingAssembly().GetName().Version.ToString(3) + ". Windows build " + build + ". O único download oficial é github.com/devchell/pack-windows. Ao abrir, o programa pergunta ao GitHub se saiu versão nova e só baixa se você aceitar. Uso gratuito. A licença (Apache 2.0 com Commons Clause) não permite vender. Sem garantia.");
    }

    // um cartão com título e explicação. Devolve a pilha para receber os controles.
    static StackPanel Bloco(string nome, string explica)
    {
        var p = new StackPanel();
        p.Children.Add(T(nome, 15, "txt", FontWeights.Bold));
        p.Children.Add(Pos(T(explica, 13, "sub"), 0, 4, 0, 10));
        pagina.Children.Add(Pos(Cartao(Pos(p, 20, 16, 20, 8), 14), 0, 0, 0, 12));
        return p;
    }

    static WrapPanel Fileira(StackPanel dono)
    {
        var w = new WrapPanel();
        dono.Children.Add(w);
        return w;
    }

    static void Chave(WrapPanel linha, string grupo, string valor, string texto, bool marcado, Action clique)
    {
        var b = Botao(texto, marcado, clique);
        b.Tag = "cfg:" + grupo + ":" + valor;
        b.Margin = new Thickness(0, 0, 8, 8);
        b.Padding = new Thickness(16, 0, 16, 0);
        System.Windows.Automation.AutomationProperties.SetName(b, Idioma.Tr(marcado && grupo != "rel" ? texto + ", selecionado" : texto));
        linha.Children.Add(b);
    }

    static string PastaComum() { return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData), "PackWindows"); }

    static string PastaExportar()
    {
        string salva = Ler("pasta.txt");
        return salva.Length > 0 && Directory.Exists(salva) ? salva : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.MyDocuments), "PackWindows");
    }

    static void AbrirPasta(string pasta)
    {
        try { Directory.CreateDirectory(pasta); }
        catch (IOException) { }
        catch (UnauthorizedAccessException) { }
        Abrir("\"" + pasta + "\"");
    }

    sealed class Dono : System.Windows.Forms.IWin32Window
    {
        public IntPtr Handle { get; set; }
    }

    static void EscolherPasta()
    {
        using (var d = new System.Windows.Forms.FolderBrowserDialog { Description = Idioma.Tr("Onde salvar o pacote de relatórios"), SelectedPath = PastaExportar() })
        {
            var dono = new Dono { Handle = new System.Windows.Interop.WindowInteropHelper(janela).Handle };
            if (d.ShowDialog(dono) != System.Windows.Forms.DialogResult.OK) return;
            Gravar("pasta.txt", d.SelectedPath);
            Registro.Usuario("Escolheu a pasta de exportação: " + d.SelectedPath);
        }
        Mostrar();
    }

    static void Exportar()
    {
        var origens = new[] {
            new[] { "registros", Registro.Pasta },
            new[] { "pc", PastaComum() },
            new[] { "usuario", Path.GetDirectoryName(Arquivo("x")) },
        };
        try
        {
            string destino = PastaExportar();
            Directory.CreateDirectory(destino);
            string zip = Path.Combine(destino, "PackWindows-relatorios-" + DateTime.Now.ToString("yyyyMMdd-HHmmss") + ".zip");
            int fora = 0;
            using (var saida = new FileStream(zip, FileMode.CreateNew))
            using (var pacote = new ZipArchive(saida, ZipArchiveMode.Create))
                foreach (var o in origens)
                {
                    if (!Directory.Exists(o[1])) continue;
                    foreach (var arquivo in Directory.GetFiles(o[1], "*", SearchOption.AllDirectories))
                    {
                        try
                        {
                            using (var entrada = new FileStream(arquivo, FileMode.Open, FileAccess.Read, FileShare.ReadWrite | FileShare.Delete))
                            using (var dentro = pacote.CreateEntry(o[0] + "/" + arquivo.Substring(o[1].Length + 1).Replace('\\', '/')).Open())
                                entrada.CopyTo(dentro);
                        }
                        catch (IOException) { fora++; }
                        catch (UnauthorizedAccessException) { fora++; }
                    }
                }
            resultadoExportar = "Pacote salvo em " + zip + (fora > 0 ? ". " + fora + " arquivo(s) estavam em uso e ficaram de fora." : ".");
            Registro.Programa(resultadoExportar);
            Abrir("/select,\"" + zip + "\"");
        }
        catch (Exception e)
        {
            resultadoExportar = "Não deu para salvar o pacote: " + e.Message;
            Registro.Erro(resultadoExportar);
        }
        Mostrar();
    }
}
