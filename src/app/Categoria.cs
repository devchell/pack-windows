// Páginas das categorias: o script de cada uma roda ao lado e a tela mostra o que ele escreve.
using System;
using System.Linq;
using System.Collections.Generic;
using System.IO;
using System.Management.Automation;
using System.Management.Automation.Runspaces;
using System.Reflection;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Windows;
using System.Windows.Controls;
using System.Windows.Input;
using System.Windows.Media;

enum Espera { Nada, Resposta, SimNao, Enter, Fim }

sealed class Trecho { public string Texto; public string Cor; }

// Os métodos públicos são chamados pelo PowerShell (ponte.ps1).
public sealed class Sessao
{
    internal readonly string Pagina, Script, Titulo;
    internal readonly object Trava = new object();
    internal readonly List<List<Trecho>> Linhas = new List<List<Trecho>>();
    internal int Versao, Marco;
    internal string Etapa = "", Pergunta = "", Status = "";
    internal int Pct = -1;
    internal Espera Espera = Espera.Nada;
    internal Atividade Atividade = new Atividade();
    internal Action Mudou;
    internal Action<string> AbrirPagina;
    // Texto de ajuda de cada opção numerada da pergunta atual.
    internal readonly Dictionary<string, string> Dicas = new Dictionary<string, string>();
    // Opções que podem entrar juntas numa fila.
    internal readonly List<string> Juntas = new List<string>();

    readonly AutoResetEvent respondeu = new AutoResetEvent(false);
    bool abertaLinha, parar, parando, cancelada, consultada;
    int consultouEm;
    string resposta = "";
    Runspace runspace;
    readonly StringBuilder pendente = new StringBuilder();

    internal Sessao(string pagina, string script, string titulo) { Pagina = pagina; Script = script; Titulo = titulo; }

    internal bool Ocupada { get { return Espera == Espera.Nada; } }

    public void Escrever(string texto, string cor, bool mesmaLinha)
    {
        lock (Trava)
        {
            texto = texto ?? "";
            if (texto.StartsWith("\r"))
            {
                // Linha que se reescreve no console: aqui vira o aviso de andamento.
                Status = texto.Trim();
                Pct = -1;
            }
            else
            {
                if (!abertaLinha) Linhas.Add(new List<Trecho>());
                Linhas[Linhas.Count - 1].Add(new Trecho { Texto = texto, Cor = cor });
                pendente.Append(texto);
                if (!mesmaLinha) { Registro.Programa(Pagina + ": " + pendente); pendente.Length = 0; }
                abertaLinha = mesmaLinha;
                if (Linhas.Count > 600) { Linhas.RemoveRange(0, 100); Marco = Math.Max(0, Marco - 100); Versao++; }
            }
        }
        Mudou();
    }

    public void PrecisaReiniciar()
    {
        Programa.FaltaReiniciar = true;
        Registro.Programa(Pagina + ": falta reiniciar o PC.");
    }

    public void Topo(int etapa, int total, string nome)
    {
        lock (Trava)
        {
            Linhas.Clear(); Dicas.Clear(); Juntas.Clear(); consultada = parando = false;
            Marco = 0; Versao++; abertaLinha = false; Status = ""; Pct = -1;
            Etapa = total > 0 ? "Etapa " + etapa + " de " + total + ": " + nome : "";
        }
        Mudou();
    }

    public void Dica(string numero, string texto) { lock (Trava) { Dicas[numero] = texto; } }
    public void Junta(string numeros) { lock (Trava) { foreach (var n in numeros.Split(new[] { ',' }, StringSplitOptions.RemoveEmptyEntries)) if (!Juntas.Contains(n)) Juntas.Add(n); } }

    public void Andamento(int feitos, int total, string texto)
    {
        lock (Trava) { Status = texto; Pct = feitos < 0 || total <= 0 ? -1 : Math.Min(100, feitos * 100 / total); }
        Mudou();
    }

    public string Perguntar(string pergunta) { return Aguardar(Espera.Resposta, pergunta); }
    public bool SimNao(string pergunta) { return Aguardar(Espera.SimNao, pergunta) == "s"; }
    public void Esperar(string texto) { Aguardar(Espera.Enter, texto); }
    public bool Parar() { lock (Trava) { var p = parar; parar = false; consultada = true; consultouEm = Environment.TickCount; return p; } }
    // Só mostra "Parar" enquanto a tarefa atual está perguntando por ele. Pedida a parada, o botão
    // continua na tela até a tarefa terminar, mesmo que ela não pergunte mais.
    internal bool Parando { get { return parando; } }
    internal bool PodeParar { get { return parando || (consultada && Environment.TickCount - consultouEm < 5000); } }
    public void Abrir(string pasta) { AbrirPagina(pasta); }

    // Respostas que o botão Executar do Início já deu aos menus. Sim/Não continua com a pessoa.
    internal readonly Queue<string> Fila = new Queue<string>();

    string Aguardar(Espera tipo, string pergunta)
    {
        string pronta = null;
        lock (Trava)
        {
            if (cancelada) throw new OperationCanceledException();
            if (tipo == Espera.Resposta && pergunta == "Número:" && Fila.Count > 0)
            {
                pronta = Fila.Dequeue();
                Registro.Usuario(Pagina + ": Executar respondeu \"" + pronta + "\"");
                parar = parando = consultada = false; Dicas.Clear(); Juntas.Clear();
                Atividade = new Atividade();
                Marco = Linhas.Count;
            }
        }
        if (pronta != null) { Mudou(); return pronta; }
        lock (Trava)
        {
            Registro.Programa(Pagina + ": perguntou: " + pergunta);
            Espera = tipo; Pergunta = pergunta; Status = ""; Pct = -1; abertaLinha = false;
        }
        Mudou();
        respondeu.WaitOne();
        lock (Trava)
        {
            if (cancelada) throw new OperationCanceledException();
            return resposta;
        }
    }

    internal void Responder(string texto, string mostrar)
    {
        lock (Trava)
        {
            if (Espera == Espera.Nada || Espera == Espera.Fim) return;
            resposta = Idioma.Digitado(texto);
            // Recusou uma confirmação: o resto da fila não vale mais.
            if (Espera == Espera.SimNao && texto != "s") Fila.Clear();
            Registro.Usuario(Pagina + ": respondeu \"" + (mostrar.Length > 0 ? mostrar : texto) + "\"");
            Espera = Espera.Nada; parar = parando = consultada = false; Dicas.Clear(); Juntas.Clear();
            Atividade = new Atividade();
            if (mostrar.Length > 0) Linhas.Add(new List<Trecho> { new Trecho { Texto = "> " + mostrar, Cor = "Fraco" } });
            Marco = Linhas.Count;
        }
        respondeu.Set();
        Mudou();
    }

    // Blocos que o programa desenha como cartão (ver Cartoes.cs).
    public void Ficha(string titulo, string faz, string pros, string contras, string impacto, string risco, string volta)
    { Bloco("#ficha", titulo, faz, pros, contras, impacto, risco, volta); }
    public void Achado(int nivel, string titulo, string fazer, string[] detalhes)
    { Bloco("#achado", new[] { "" + nivel, titulo, fazer }.Concat(detalhes ?? new string[0]).ToArray()); }
    public void Campo(string rotulo, string valor, string cor) { Bloco("#campo", rotulo, valor, cor); }

    void Bloco(string tipo, params string[] campos)
    {
        Registro.Programa(Pagina + ": " + string.Join(" | ", campos));
        lock (Trava)
        {
            Linhas.Add(new List<Trecho> { new Trecho { Texto = string.Join("\u001f", campos), Cor = tipo } });
            abertaLinha = false;
        }
        Mudou();
    }

    internal void PedirParada() { Registro.Usuario(Pagina + ": pediu para parar"); lock (Trava) parar = parando = true; Mudou(); }

    internal void Cancelar()
    {
        Registro.Programa(Pagina + ": tarefa encerrada");
        lock (Trava) cancelada = true;
        respondeu.Set();
    }

    internal void Iniciar()
    {
        var t = new Thread(Rodar) { IsBackground = true };
        t.SetApartmentState(ApartmentState.STA);
        t.Start();
    }

    static string Recurso(string nome)
    {
        using (var r = new StreamReader(Assembly.GetExecutingAssembly().GetManifestResourceStream(nome), Encoding.UTF8))
            return r.ReadToEnd();
    }

    void Rodar()
    {
        try
        {
            var build = Convert.ToInt32(Microsoft.Win32.Registry.GetValue(@"HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows NT\CurrentVersion", "CurrentBuild", "0"));
            var tudo = new StringBuilder();
            foreach (var parte in new[] { "00-base.ps1", "10-tela.ps1", "20-sistema.ps1", "30-diario.ps1", "40-ponto.ps1", "50-acoes.ps1", "55-catalogo.ps1", "60-relatorio.ps1", "70-comum.ps1", Script + ".ps1", "ponte.ps1" })
                tudo.AppendLine(Recurso(parte));
            tudo.Replace("@@NOME@@", Script).Replace("@@TITULO@@", Titulo).Replace("@@VERSAO@@", "1.2.0").Replace("@@ALVO@@", build >= 22000 ? "win11" : "win10");

            Environment.SetEnvironmentVariable("PSModulePath", Path.Combine(Environment.SystemDirectory, @"WindowsPowerShell\v1.0\Modules"));
            Environment.SetEnvironmentVariable("PSExecutionPolicyPreference", "Bypass");
            using (runspace = RunspaceFactory.CreateRunspace(InitialSessionState.CreateDefault()))
            {
                runspace.ApartmentState = ApartmentState.STA;
                runspace.ThreadOptions = PSThreadOptions.UseCurrentThread;
                runspace.Open();
                runspace.SessionStateProxy.SetVariable("PackHost", this);
                runspace.SessionStateProxy.SetVariable("RegistroPW", new RegistroPS());
                using (var ps = PowerShell.Create())
                {
                    ps.Runspace = runspace;
                    ps.AddScript(tudo.ToString(), false).Invoke();
                    ps.Commands.Clear();
                    ps.AddCommand("Start-CategoriaPW").AddArgument(Script).Invoke();
                }
            }
        }
        catch (Exception e)
        {
            Registro.Erro(Pagina + ": " + e.Message);
            if (!cancelada) Escrever("Esta tela parou por um erro. Reinicie o PC e tente de novo.\nDetalhe técnico (PW-APP): " + e.Message, "Ruim", false);
        }
        lock (Trava) { Espera = Espera.Fim; Status = ""; Pct = -1; }
        Mudou();
    }
}

static partial class Programa
{
    static readonly Dictionary<string, string> Scripts = new Dictionary<string, string>
    {
        { "diagnostico", "Diagnostico" }, { "reparo", "Reparo-do-Windows" }, { "limpeza", "Limpeza" },
        { "seguranca", "Seguranca" }, { "rede", "Rede" }, { "processos", "Processos-e-Boot" },
        { "fps", "FPS" }, { "debloat", "Debloat" },
    };
    static readonly Dictionary<string, Sessao> sessoes = new Dictionary<string, Sessao>();

    // Partes da tela da categoria aberta agora.
    static Sessao vista;
    static int vistaVersao, vistaLinhas;
    static string vistaUltima;
    static string vistaEntrada;
    static TextBlock vEtapa, vStatus;
    static ProgressBar vBarra;
    static StackPanel vSaida, vEntrada;
    static FrameworkElement vAndamento, vParar;
    static int pendente;

    static bool TarefaRodando()
    {
        foreach (var s in sessoes.Values) if (s.Ocupada) return true;
        return false;
    }

    static void EncerrarSessoes()
    {
        foreach (var s in sessoes.Values) s.Cancelar();
    }

    static void Executar(string id, params string[] respostas)
    {
        if (TarefaRodando() || ocupado != null) { aviso = "Espere a tarefa atual terminar."; Mostrar(); return; }
        Sessao antiga;
        if (sessoes.TryGetValue(id, out antiga)) { antiga.Cancelar(); sessoes.Remove(id); }
        Comecar(id, respostas);
        Ir(id);
    }

    static void Comecar(string id, params string[] respostas)
    {
        string titulo = id;
        foreach (var m in Menu) if (m[0] == id) titulo = m[1];
        var s = new Sessao(id, Scripts[id], titulo);
        s.Mudou = () =>
        {
            // Junta muitas mudanças seguidas em um só desenho.
            if (Interlocked.Exchange(ref pendente, 1) == 1) return;
            janela.Dispatcher.BeginInvoke(new Action(() => { Interlocked.Exchange(ref pendente, 0); Atualizar(); }));
        };
        s.AbrirPagina = pasta => janela.Dispatcher.BeginInvoke(new Action(() =>
        {
            foreach (var par in Scripts) if (par.Value == pasta) Ir(par.Key);
        }));
        sessoes[id] = s;
        foreach (var r in respostas) s.Fila.Enqueue(r);
        s.Iniciar();
    }

    static void Categoria(string id)
    {
        Sessao s;
        if (!sessoes.TryGetValue(id, out s))
        {
            if (TarefaRodando())
            {
                var aviso = new StackPanel { Margin = new Thickness(32, 28, 32, 28) };
                aviso.Children.Add(T("Outra tarefa ainda está rodando", 18, "txt", FontWeights.Bold));
                aviso.Children.Add(Pos(T("Espere ela terminar e abra esta página de novo. Duas mexendo no Windows ao mesmo tempo pode dar problema.", 13, "sub"), 0, 8, 0, 0));
                pagina.Children.Add(Cartao(aviso, 20));
                return;
            }
            Comecar(id);
            s = sessoes[id];
        }

        vista = s;
        vistaVersao = -1; vistaLinhas = 0; vistaEntrada = null;

        var topo = new StackPanel { Margin = new Thickness(24, 16, 24, 16) };
        vEtapa = T("", 13, "sub", FontWeights.SemiBold);
        topo.Children.Add(vEtapa);
        var andamento = new DockPanel { Margin = new Thickness(0, 10, 0, 0) };
        var parar = Botao("Parar", false, () => vista.PedirParada());
        DockPanel.SetDock(parar, Dock.Right);
        andamento.Children.Add(parar);
        vParar = parar;
        var coluna = new StackPanel { VerticalAlignment = VerticalAlignment.Center, Margin = new Thickness(0, 0, 16, 0) };
        andamento.Children.Add(coluna);
        vAndamento = andamento;
        topo.Children.Add(andamento);
        CartaoDeAndamento(topo, coluna);
        Observar();
        pagina.Children.Add(Cartao(topo, 16));

        vSaida = new StackPanel { Margin = new Thickness(24, 20, 24, 20) };
        pagina.Children.Add(Pos(Cartao(vSaida, 16), 0, 12, 0, 0));

        vEntrada = new StackPanel { Margin = new Thickness(0, 12, 0, 24) };
        pagina.Children.Add(vEntrada);
        Atualizar();
    }

    static Brush Tinta(string cor)
    {
        if (cor == "Bom") return Cor("#2E9E5B");
        if (cor == "Ruim") return Cor("#D9534F");
        if (cor == "Atencao") return Cor("#C98A1B");
        return null;
    }

    static void Atualizar()
    {
        var s = vista;
        if (s == null || atual != s.Pagina) return;
        lock (s.Trava)
        {
            if (vistaVersao != s.Versao) { vSaida.Children.Clear(); vistaLinhas = 0; vistaVersao = s.Versao; }
            // A última linha desenhada pode ter ganhado texto. Sem texto novo, ela fica como está:
            // redesenhar trazia de volta a linha da opção que já virou botão.
            if (vistaLinhas > 0 && vistaLinhas <= s.Linhas.Count && TextoDe(s.Linhas[vistaLinhas - 1]) != vistaUltima)
            {
                vSaida.Children.RemoveAt(vSaida.Children.Count - 1);
                vistaLinhas--;
            }
            for (; vistaLinhas < s.Linhas.Count; vistaLinhas++)
            {
                vSaida.Children.Add(DesenharLinha(s.Linhas[vistaLinhas]));
            }
            vistaUltima = vistaLinhas > 0 ? TextoDe(s.Linhas[vistaLinhas - 1]) : null;

            vEtapa.Text = Idioma.Tr(s.Etapa.Length > 0 ? s.Etapa : "Abrindo...");
            vAndamento.Visibility = s.Espera == Espera.Nada ? Visibility.Visible : Visibility.Collapsed;
            vParar.Visibility = s.PodeParar ? Visibility.Visible : Visibility.Collapsed;
            vParar.IsEnabled = !s.Parando;
            ((Button)vParar).Content = Idioma.Tr(s.Parando ? "Parando..." : "Parar");
            vStatus.Text = Idioma.Tr(s.Status.Length > 0 ? s.Status : "Trabalhando...");
            vBarra.IsIndeterminate = s.Pct < 0 && SystemParameters.ClientAreaAnimation;
            double pct = Math.Max(0, s.Pct);
            if (Movimento) vBarra.BeginAnimation(System.Windows.Controls.Primitives.RangeBase.ValueProperty, new System.Windows.Media.Animation.DoubleAnimation(pct, TimeSpan.FromMilliseconds(400)));
            else vBarra.Value = pct;
            Detalhar();

            var chave = s.Espera + "|" + s.Versao + "|" + s.Marco + "|" + s.Pergunta;
            if (chave != vistaEntrada)
            {
                vistaEntrada = chave;
                Entrada(s);
                // Depois do Entrada: ele conta os itens para decidir se mostra o campo de texto.
                if (FaltaReiniciar && s.Espera != Espera.Nada)
                    vEntrada.Children.Insert(0, Decisao("Falta reiniciar o PC para terminar", Escolher("Reiniciar o PC", true, Reiniciar)));
                // O que virou botão não precisa aparecer duas vezes.
                bool vazia = true, instrucao = false;
                for (int i = 0; i < vSaida.Children.Count; i++)
                {
                    var linha = (FrameworkElement)vSaida.Children[i];
                    var botao = s.Espera == Espera.Resposta && i >= s.Marco && (Opcao.IsMatch(TextoDe(s.Linhas[i])) || Titulo(s, i));
                    // Sem linhas em branco seguidas depois que as opções saem.
                    var texto = TextoDe(s.Linhas[i]).Trim();
                    var branca = texto.Length == 0;
                    // Instrução de teclado só vale no console; vai até a próxima linha vazia.
                    if (branca) instrucao = false;
                    else if (s.Espera == Espera.Resposta && i >= s.Marco && SoDoConsole.IsMatch(texto)) instrucao = true;
                    var fora = botao || instrucao;
                    linha.Visibility = fora || (branca && vazia) ? Visibility.Collapsed : Visibility.Visible;
                    if (!fora) vazia = branca;
                }
            }
            // Sem texto à vista, a caixa de saída some em vez de ficar em branco.
            var temTexto = Enumerable.Range(0, vistaLinhas).Any(i => vSaida.Children[i].Visibility == Visibility.Visible && TextoDe(s.Linhas[i]).Trim().Length > 0);
            ((FrameworkElement)vSaida.Parent).Visibility = temTexto ? Visibility.Visible : Visibility.Collapsed;
        }
    }

    // Vale até o programa fechar: só o reinício resolve.
    public static bool FaltaReiniciar;

    static readonly Regex Opcao = new Regex(@"^\s{2,6}(\d{1,2})\s{2,}(\S.*)$");

    static readonly Regex SoDoConsole = new Regex(@"^(Pode juntar:|Enter repete a última|Digite o número de um item)");

    static string TextoDe(List<Trecho> linha)
    {
        var texto = new StringBuilder();
        foreach (var p in linha) texto.Append(p.Texto);
        return texto.ToString();
    }

    // Linha que dá nome a um grupo de opções: vem depois de uma linha vazia e antes de uma opção.
    static bool Titulo(Sessao s, int i)
    {
        if (s.Linhas[i][0].Cor.StartsWith("#")) return false;
        if (i + 1 >= s.Linhas.Count || !Opcao.IsMatch(TextoDe(s.Linhas[i + 1]))) return false;
        return TextoDe(s.Linhas[i]).Trim().Length > 0 && (i == s.Marco || TextoDe(s.Linhas[i - 1]).Trim().Length == 0);
    }

    // Os botões saem das opções numeradas que o script acabou de escrever.
    static void Entrada(Sessao s)
    {
        vEntrada.Children.Clear();
        if (s.Espera == Espera.Nada) return;
        if (s.Espera == Espera.Fim)
        {
            vEntrada.Children.Add(Decisao("", Escolher("Começar de novo", true, () => { sessoes.Remove(s.Pagina); Mostrar(); })));
            return;
        }
        if (s.Espera == Espera.SimNao)
        {
            vEntrada.Children.Add(Decisao(s.Pergunta, Escolher("Sim", true, () => s.Responder("s", "Sim")), Escolher("Não", false, () => s.Responder("n", "Não"))));
            return;
        }
        if (s.Espera == Espera.Enter)
        {
            var rotulo = s.Pergunta.IndexOf("fechar", StringComparison.OrdinalIgnoreCase) >= 0 ? "Fechar" : "Continuar";
            vEntrada.Children.Add(Decisao("", Escolher(rotulo, true, () => s.Responder("", ""))));
            return;
        }

        var opcoes = new List<string[]>();
        for (int i = s.Marco; i < s.Linhas.Count; i++)
        {
            var m = Opcao.Match(TextoDe(s.Linhas[i]));
            if (!m.Success)
            {
                if (Titulo(s, i)) opcoes.Add(new[] { "", TextoDe(s.Linhas[i]).Trim() });
                continue;
            }
            opcoes.RemoveAll(o => o[0] == m.Groups[1].Value);
            opcoes.Add(new[] { m.Groups[1].Value, m.Groups[2].Value.Trim() });
        }
        bool varias = s.Pergunta.Contains("juntar") || s.Pergunta == "Testes:";
        List<string> juntas;
        lock (s.Trava) juntas = new List<string>(s.Juntas);
        bool fila = !varias && juntas.Count > 0;
        bool paginas = s.Pergunta.StartsWith("Enter para a próxima página");
        bool confirma = s.Pergunta.Contains("REINICIAR");
        var tituloTela = fila ? "Pode marcar várias"
            : s.Pergunta == "Número:" ? "Escolha uma opção"
            : s.Pergunta == "Testes:" ? "Marque um ou mais"
            : paginas ? "Ver mais pontos"
            : confirma ? "Digite REINICIAR para começar"
            : Regex.Replace(s.Pergunta, @"\s*Pode juntar.*$", "").TrimEnd(':');
        vEntrada.Children.Add(Pos(T(tituloTela, 15, "txt", FontWeights.Bold), 0, 0, 0, fila ? 4 : 10));
        if (fila) vEntrada.Children.Add(Pos(T("Marque o que quiser e clique em Executar marcadas. Elas rodam uma de cada vez, na ordem dos números. As sem caixa rodam sozinhas, com um clique.", 13, "sub"), 0, 0, 0, 12));

        // A última escolha de testes já vem marcada.
        var antes = new List<string>();
        foreach (var l in s.Linhas.Skip(s.Marco))
        {
            var r = Regex.Match(TextoDe(l), @"Enter repete a última escolha: ([\d, ]+)");
            if (r.Success) foreach (var n in r.Groups[1].Value.Split(',')) antes.Add(n.Trim());
        }

        var marcadas = new List<CheckBox>();
        var sozinhas = new List<FrameworkElement>();
        var secao = "";
        WrapPanel grade = null;
        bool temGrupo = opcoes.Exists(o => o[0] == "");
        Action<FrameworkElement> por = e =>
        {
            if (grade == null) { grade = Grade(); vEntrada.Children.Add(grade); }
            grade.Children.Add(e);
        };
        foreach (var o in opcoes)
        {
            var numero = o[0];
            if (numero == "")
            {
                grade = null;
                // Na fila, o título do grupo só aparece se sobrar caixa de marcar nele.
                if (fila) { secao = o[1]; continue; }
                vEntrada.Children.Add(Pos(T(o[1], 13, "sub", FontWeights.SemiBold), 0, 6, 0, 8));
                continue;
            }
            var nome = Regex.Replace(o[1], @"\s{2,}", "  ");
            // No app, quem sai de uma categoria é a barra lateral.
            if (numero == "0" && nome == "Sair") continue;
            if ((varias && numero != "0") || (fila && juntas.Contains(numero)))
            {
                if (secao != "") { vEntrada.Children.Add(Pos(T(secao, 13, "sub", FontWeights.SemiBold), 0, 6, 0, 8)); secao = ""; grade = null; }
                var c = new CheckBox { Style = (Style)janela.FindResource("blocoMarca"), Content = Miolo(nome, "txt", "sub"), Tag = numero };
                Rotular(c, nome);
                c.IsChecked = antes.Contains(numero);
                if (varias) c.Uid = "✔";
                Ajudar(c, s, numero);
                marcadas.Add(c);
                por(Medir(c));
            }
            else
            {
                // Com grupos, o "Voltar" não pode parecer parte do último grupo.
                if (numero == "0" && (temGrupo || varias || fila)) grade = null;
                var b = Bloco(nome, false, () => s.Responder(numero, nome));
                if (fila && numero != "0") sozinhas.Add(b); else por(b);
            }
        }
        // "Confirmar" e "Voltar" ficam juntos, numa linha abaixo das caixas.
        if (marcadas.Count > 0 && (fila || !opcoes.Exists(o => o[0] == "0"))) grade = null;
        if (marcadas.Count > 0)
        {
            var confirmar = Bloco(fila ? "Executar marcadas" : "Confirmar marcadas", true, () =>
            {
                var numeros = new List<string>();
                foreach (var c in marcadas) if (c.IsChecked == true) numeros.Add((string)c.Tag);
                if (fila) numeros.Sort((x1, x2) => juntas.IndexOf(x1).CompareTo(juntas.IndexOf(x2)));
                if (numeros.Count > 0) s.Responder(string.Join(",", numeros), string.Join(",", numeros));
            });
            por(confirmar);
            if (fila)
            {
                // O número dentro da caixa é a posição na fila.
                Action renumerar = () =>
                {
                    var posicao = 0;
                    foreach (var num in juntas)
                        foreach (var marca in marcadas)
                            if ((string)marca.Tag == num)
                            {
                                marca.Uid = marca.IsChecked == true ? (++posicao).ToString() : "";
                                System.Windows.Automation.AutomationProperties.SetItemStatus(marca, marca.Uid == "" ? "" : Idioma.Tr("Posição " + marca.Uid + " na fila"));
                            }
                    confirmar.IsEnabled = posicao > 0;
                    confirmar.Opacity = posicao > 0 ? 1 : 0.45;
                };
                foreach (var marca in marcadas) { marca.Checked += (de, ev) => renumerar(); marca.Unchecked += (de, ev) => renumerar(); }
                renumerar();
            }
        }
        if (sozinhas.Count > 0)
        {
            vEntrada.Children.Add(Pos(T("Estas rodam sozinhas", 13, "sub", FontWeights.SemiBold), 0, 6, 0, 8));
            grade = null;
            foreach (var b2 in sozinhas) por(b2);
        }

        if (!opcoes.Exists(o => o[0] == "0") && s.Linhas.Skip(s.Marco).Any(l => Regex.IsMatch(TextoDe(l), @"\b0 (para )?volta")))
            por(Bloco("Voltar", false, () => s.Responder("0", "Voltar")));

        if (paginas)
            por(Bloco("Próxima página", false, () => s.Responder("", "Próxima página")));
        if (confirma)
            por(Bloco("Voltar", false, () => s.Responder("", "Voltar")));

        // Campo de texto só onde o botão não resolve: data, caminho e a palavra REINICIAR.
        bool digitar = confirma || s.Pergunta.Contains("caminho") || s.Pergunta.StartsWith("Quando") || vEntrada.Children.Count == 1;
        if (!digitar) return;
        var linhaCampo = new DockPanel { Margin = new Thickness(0, 8, 0, 0), MaxWidth = 520, HorizontalAlignment = HorizontalAlignment.Left };
        var campo = new TextBox { Width = 360, MinHeight = 44, FontSize = 14, Padding = new Thickness(10, 0, 10, 0), VerticalContentAlignment = VerticalAlignment.Center };
        campo.SetResourceReference(Control.BackgroundProperty, "card");
        campo.SetResourceReference(Control.ForegroundProperty, "txt");
        campo.SetResourceReference(Control.BorderBrushProperty, "linha");
        System.Windows.Automation.AutomationProperties.SetName(campo, Idioma.Tr("Resposta"));
        Action enviar = () => s.Responder(campo.Text, campo.Text);
        campo.KeyDown += (o, e) => { if (e.Key == Key.Enter) enviar(); };
        linhaCampo.Children.Add(campo);
        linhaCampo.Children.Add(Pos(Botao("Enviar", false, enviar), 10, 0, 0, 0));
        vEntrada.Children.Add(linhaCampo);
    }

    // A ajuda do item fica no próprio bloco: um "?" no canto, com o texto na dica e no leitor de tela.
    static void Ajudar(ContentControl bloco, Sessao s, string numero)
    {
        string ajuda;
        if (!s.Dicas.TryGetValue(numero, out ajuda)) return;
        var area = new Grid();
        var miolo = (UIElement)bloco.Content;
        bloco.Content = null;
        area.Children.Add(miolo);
        var marca = T("?", 12, "sub", FontWeights.Bold);
        marca.HorizontalAlignment = HorizontalAlignment.Right;
        marca.VerticalAlignment = VerticalAlignment.Top;
        area.Children.Add(marca);
        bloco.Content = area;
        bloco.ToolTip = new TextBlock { Text = Idioma.Tr(ajuda), TextWrapping = TextWrapping.Wrap, MaxWidth = 360 };
        ToolTipService.SetShowDuration(bloco, 60000);
        System.Windows.Automation.AutomationProperties.SetHelpText(bloco, Idioma.Tr(ajuda));
    }

    static Button Esquerda(Button b) { b.HorizontalAlignment = HorizontalAlignment.Left; return b; }

    // ---------- blocos das opções: todos do mesmo tamanho, ícone em cima e nome embaixo ----------
    static WrapPanel Grade(params FrameworkElement[] blocos)
    {
        var g = new WrapPanel();
        foreach (var b in blocos) g.Children.Add(b);
        return g;
    }

    static T Medir<T>(T e) where T : FrameworkElement
    {
        e.Width = 160; e.Height = 128;
        e.Margin = new Thickness(0, 0, 12, 12);
        return e;
    }

    static void Rotular(FrameworkElement e, string nome)
    {
        nome = Idioma.Tr(nome);
        System.Windows.Automation.AutomationProperties.SetName(e, nome);
        e.ToolTip = nome;
    }

    static Button Bloco(string nome, bool cheio, Action clique)
    {
        var b = Botao(nome, cheio, clique);
        b.Content = Miolo(nome, cheio ? "sforte" : "txt", cheio ? "sforte" : "sub");
        b.Padding = new Thickness(8, 0, 8, 0);
        Rotular(b, nome);
        return Medir(b);
    }

    static StackPanel Miolo(string nome, string cor, string corDetalhe)
    {
        // "Nome   (detalhe)", "Nome (detalhe)" e "Nome: detalhe" viram título e linha menor.
        var visto = Idioma.Tr(nome);
        var partes = Regex.Match(visto, @"^(.+?)(?:\s{2,}|\s+(?=\()|:\s+)(.+)$");
        var titulo = partes.Success ? partes.Groups[1].Value : visto;
        var detalhe = partes.Success ? partes.Groups[2].Value.Trim().Trim('(', ')') : "";

        var miolo = new StackPanel { Width = 140, Height = 98 };
        var icone = Icone(IconeDaOpcao(nome), 20, null);
        icone.SetResourceReference(System.Windows.Shapes.Shape.FillProperty, cor);
        icone.HorizontalAlignment = HorizontalAlignment.Center;
        icone.VerticalAlignment = VerticalAlignment.Center;
        var fundo = new Border { Width = 40, Height = 40, CornerRadius = new CornerRadius(10), Child = icone, HorizontalAlignment = HorizontalAlignment.Center };
        // No bloco preenchido o ícone já contrasta com o fundo.
        if (cor != "sforte") fundo.SetResourceReference(Border.BackgroundProperty, "win");
        miolo.Children.Add(fundo);

        var t = T(titulo, 12.5, cor, FontWeights.SemiBold);
        t.TextAlignment = TextAlignment.Center;
        t.TextTrimming = TextTrimming.CharacterEllipsis;
        t.LineHeight = 16; t.LineStackingStrategy = LineStackingStrategy.BlockLineHeight;
        t.MaxHeight = 48;
        miolo.Children.Add(Pos(t, 0, 10, 0, 0));
        // A linha menor só cabe embaixo de um título curto; o texto inteiro fica na dica.
        if (detalhe.Length > 0 && titulo.Length <= 20)
        {
            var d = T(detalhe, 10.5, corDetalhe);
            d.TextAlignment = TextAlignment.Center;
            d.TextTrimming = TextTrimming.CharacterEllipsis;
            d.LineHeight = 14; d.LineStackingStrategy = LineStackingStrategy.BlockLineHeight;
            d.MaxHeight = 28;
            miolo.Children.Add(Pos(d, 0, 2, 0, 0));
        }
        return miolo;
    }

    // A primeira palavra-chave que aparecer no nome decide o ícone.
    static readonly string[][] IconesPorTermo = {
        new[] { "reset completo da internet", "wand-magic-sparkles" },
        new[] { "cache de dns", "eraser" },
        new[] { "endereço novo", "rotate-left" },
        new[] { "tabelas da rede", "list" },
        new[] { "reiniciar a placa", "power-off" },
        new[] { "winsock", "puzzle-piece" },
        new[] { "tcp/ip", "screwdriver-wrench" },
        new[] { "ajustes do tcp", "gauge-high" },
        new[] { "tirar o proxy", "xmark" },
        new[] { "dns para automático", "bolt" },
        new[] { "toda a rede", "triangle-exclamation" },
        new[] { "ip e dns de antes", "clock-rotate-left" },
        new[] { "temporários da sua", "broom" }, new[] { "temporários do windows", "spray-can-sparkles" },
        new[] { "usando a internet", "signal" }, new[] { "placa de rede", "ethernet" }, new[] { "busca agressiva", "virus" },
        new[] { "remoção da microsoft", "screwdriver-wrench" }, new[] { "exclus", "eye" }, new[] { "rápida ou completa", "magnifying-glass" },
        new[] { "inicia sozinho", "rocket" }, new[] { "jogos? em janela", "window-restore" }, new[] { "remover aplicativos", "trash" },
        new[] { "^voltar", "arrow-left" }, new[] { "^sair", "arrow-right-from-bracket" },
        new[] { "^sim$", "check" }, new[] { "^não$|^fechar$", "xmark" }, new[] { "^continuar", "play" },
        new[] { "começar de novo|desfaz|atualizar", "rotate-left" }, new[] { "confirmar|marcadas|escolher os testes", "list-check" },
        new[] { "criar um ponto", "plus" }, new[] { "todos os pontos", "list" }, new[] { "qual ponto", "magnifying-glass" },
        new[] { "restauração do sistema", "window-restore" }, new[] { "relatórios? antigos? de erro|tela azul,", "triangle-exclamation" },
        new[] { "relatório", "file-lines" }, new[] { "tela azul|temporário|relatórios antigos$", "trash" },
        new[] { "prefetch", "eraser" }, new[] { "quanto dá|liberar", "magnifying-glass" },
        new[] { "medir a estabilidade|pesados", "chart-line" }, new[] { "tempo de inicialização|medir", "stopwatch" },
        new[] { "^discos", "hard-drive" }, new[] { "^erros", "bug" }, new[] { "erros", "triangle-exclamation" }, new[] { "disco", "hard-drive" }, new[] { "mudou", "clock-rotate-left" },
        new[] { "reparar|arrumar", "screwdriver-wrench" }, new[] { "arquivos do windows", "stethoscope" },
        new[] { "wi-fi", "wifi" }, new[] { "dns|hosts|internet|busca", "globe" }, new[] { "conexão|de rede", "network-wired" },
        new[] { "^rápida", "bolt" }, new[] { "^completa", "hard-drive" }, new[] { "minerador", "bug" },
        new[] { "agressiva|remoção da microsoft|vírus", "virus" }, new[] { "desligado|inicia|inicialização", "power-off" },
        new[] { "proteção|exclus|verificação|defender", "shield-halved" },
        new[] { "gravação", "video" }, new[] { "placa de vídeo|drivers", "microchip" }, new[] { "modo de jogo|jogos? em janela", "gamepad" },
        new[] { "energia", "bolt" }, new[] { "transparência|animaç", "wand-magic-sparkles" },
        new[] { "loja", "store" }, new[] { "widgets|notícias", "newspaper" }, new[] { "sugest", "puzzle-piece" },
        new[] { "veio instalado|vieram com", "box-open" }, new[] { "segurando|ver o que|analisar", "magnifying-glass" },
        new[] { "fechar programas", "xmark" }, new[] { "jogo", "gamepad" }
    };

    static string IconeDaOpcao(string nome)
    {
        foreach (var par in IconesPorTermo)
            if (Regex.IsMatch(nome, par[0], RegexOptions.IgnoreCase)) return par[1];
        return "window-restore";
    }
}
