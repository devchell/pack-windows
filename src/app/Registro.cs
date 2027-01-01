using System;
using System.Globalization;
using System.IO;
using System.Linq;
using System.Text;
using System.Windows;
using System.Windows.Automation;
using System.Windows.Controls;
using System.Windows.Controls.Primitives;
using System.Windows.Media;

// Registro de tudo o que acontece: o que a pessoa fez e o que o programa fez.
// Fica em Arquivos de Programas\PackWindows\Logs, um arquivo por dia, por 30 dias.
// Só quem é administrador consegue alterar. Nada sai do PC.
// Uma falha ao registrar nunca pode derrubar o programa.
static class Registro
{
    const int Dias = 30;
    static readonly object trava = new object();
    internal static readonly string Pasta = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), @"PackWindows\Logs");

    internal static void Usuario(string texto) { Gravar("USUARIO ", texto); }
    internal static void Programa(string texto) { Gravar("PROGRAMA", texto); }
    internal static void Erro(string texto) { Gravar("ERRO    ", texto); }

    static void Gravar(string origem, string texto)
    {
        texto = (texto ?? "").Replace("\r", " ").Replace("\n", " ").Trim();
        if (texto.Length == 0) return;
        var agora = DateTime.Now;
        try
        {
            lock (trava)
            {
                Directory.CreateDirectory(Pasta);
                File.AppendAllText(Path.Combine(Pasta, agora.ToString("yyyy-MM-dd", CultureInfo.InvariantCulture) + ".log"),
                    agora.ToString("HH:mm:ss", CultureInfo.InvariantCulture) + " | " + origem + " | " + texto + "\r\n", new UTF8Encoding(false));
            }
        }
        catch (Exception) { }
    }

    internal static void Iniciar()
    {
        Limpar();
        var build = Microsoft.Win32.Registry.GetValue(@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild", "?");
        Programa("Pack Windows aberto. Windows build " + build + ".");
        AppDomain.CurrentDomain.UnhandledException += (o, e) => Erro("O programa caiu: " + e.ExceptionObject);
        // Um só ponto pega o clique em qualquer botão da janela.
        EventManager.RegisterClassHandler(typeof(ButtonBase), ButtonBase.ClickEvent,
            new RoutedEventHandler((o, e) => { var b = o as ButtonBase; if (b != null) Usuario("Clicou em \"" + Rotulo(b) + "\""); }));
    }

    // Apaga só os arquivos que este registro criou e que passaram do prazo.
    static void Limpar()
    {
        try
        {
            if (!Directory.Exists(Pasta)) return;
            foreach (var arquivo in Directory.GetFiles(Pasta, "*.log"))
            {
                DateTime dia;
                if (DateTime.TryParseExact(Path.GetFileNameWithoutExtension(arquivo), "yyyy-MM-dd", CultureInfo.InvariantCulture, DateTimeStyles.None, out dia)
                    && dia < DateTime.Today.AddDays(-Dias))
                    File.Delete(arquivo);
            }
        }
        catch (Exception) { }
    }

    static string Rotulo(ButtonBase b)
    {
        var nome = AutomationProperties.GetName(b);
        if (!string.IsNullOrEmpty(nome)) return nome;
        var texto = b.Content as string;
        if (texto != null) return texto;
        var partes = Textos(b).Take(3).ToArray();
        if (partes.Length > 0) return string.Join(" / ", partes);
        if (!string.IsNullOrEmpty(b.Name)) return b.Name;
        return "" + b.Tag;
    }

    static System.Collections.Generic.IEnumerable<string> Textos(DependencyObject o)
    {
        foreach (var filho in LogicalTreeHelper.GetChildren(o).OfType<DependencyObject>())
        {
            var t = filho as TextBlock;
            if (t != null) { if (t.Text.Length > 1) yield return t.Text; }
            else foreach (var x in Textos(filho)) yield return x;
        }
    }
}

// O que os scripts do PowerShell usam para escrever no registro.
public sealed class RegistroPS
{
    public void Programa(string texto) { Registro.Programa(texto); }
}
