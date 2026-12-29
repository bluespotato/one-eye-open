<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">Feche o MacBook. Ele continua trabalhando quando deve e dorme quando não deve.<br>
Gratuito e de código aberto.</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<a href="README.es.md">Español</a> ·
<a href="README.fr.md">Français</a> ·
<a href="README.de.md">Deutsch</a> ·
<b>Português (Brasil)</b> ·
<a href="README.ru.md">Русский</a></p>

O One Eye Open é um pequeno app da barra de menus para MacBook. Não há nada para ligar nem timer para ajustar. Ele vê como o Mac está sendo alimentado e decide sozinho:

| | Com a tampa fechada |
|---|---|
| **Na tomada** | Fica acordado. Downloads, builds e agentes de programação continuam, e você ainda acessa o Mac remotamente. |
| **Na bateria** | Só fica acordado enquanto o [Claude Code](https://claude.com/claude-code) ou o [Codex](https://openai.com/codex/) está trabalhando, com a tela apagada e o Modo Pouca Energia ativado. Depois de 10 minutos sem atividade do agente, ele dorme. |

Na bateria, ele também dorme se a carga cair abaixo de 20% ou se o Mac esquentar. Depois que dorme, continua assim até você abrir a tampa ou ligá-lo na tomada, então não acorda dentro da mochila.

<p align="center"><img src="../images/menu.png" width="606" alt="O menu e o submenu On Battery, com o limite de bateria e o tempo de inatividade"></p>

## Instalação

1. Baixe o **One-Eye-Open-1.0.0.zip** na [versão mais recente](https://github.com/bluespotato/one-eye-open/releases/latest) e abra o arquivo.
2. Arraste o **One Eye Open** para a pasta **Aplicativos**.
3. Abra o app. O macOS o bloqueia na primeira vez; veja abaixo o que fazer.
4. Clique em **Install** e digite sua senha. Isso instala o programa auxiliar que controla o repouso.

Você precisa de um MacBook com macOS 14 ou posterior. O app foi testado no macOS 15, 26 e 27, mas não no 14. A interface do app é em inglês.

### Primeira abertura

O app não é autenticado pela Apple, pois isso exige uma conta de desenvolvedor paga. Por isso o macOS diz que não pôde verificá-lo. Para abrir mesmo assim:

1. Feche a mensagem com **OK**.
2. Vá em **Ajustes do Sistema → Privacidade e Segurança** e role para baixo.
3. Ao lado da mensagem sobre o One Eye Open, clique em **Abrir Mesmo Assim** e confirme com sua senha ou Touch ID.

Isso só é necessário uma vez por download. Se preferir, compile o app você mesmo.

### Compilar você mesmo

É preciso ter o Xcode ou as ferramentas de linha de comando dele (`xcode-select --install`).

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

Depois, arraste o app para Aplicativos. Um app compilado por você não é bloqueado.

## Uso

**Clique** no ícone para pausar ou retomar. **Clique com o botão direito** para ver o estado e as opções.

| Ícone | Significado |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook com um raio"> | Na tomada. Fica acordado com a tampa fechada. |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook com brilhos"> | Na bateria, com um agente trabalhando. Fica acordado com a tampa fechada. |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | Na bateria, sem agente trabalhando. Dorme normalmente. |
| <img src="../images/state-paused.png" width="64" alt="MacBook com uma lua"> | Pausado. Dorme normalmente até você clicar de novo, mesmo depois de reiniciar. |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook com um sinal de alerta"> | O Mac não está fazendo o que deveria. Clique com o botão direito para ver o motivo. |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook com uma engrenagem"> | O programa auxiliar ainda não está instalado. Clique para instalar. |

Em **On Battery**, no menu, você pode mudar o limite de bateria e o tempo de inatividade, ou desativar a opção de ficar acordado na bateria.

**Quit** só remove o ícone; o programa auxiliar continua funcionando. Para pará-lo, pause ou desinstale.

### Dispositivos conectados

Um disco externo pode continuar consumindo energia enquanto o Mac dorme. No MacBook Pro em que este app foi criado, um SSD usava cerca de 0,9 W durante o repouso, o que gastou de 7 a 8% da bateria em seis horas.

Por isso, quando algo conectado por USB-C consome energia, o menu mostra quanto. Se for fechar a tampa na bateria, ejete o disco e desconecte-o antes. O número é o consumo neste momento; durante o repouso pode ser menor. Nem todo Mac informa esse valor e, nesse caso, a linha não aparece.

### Desinstalar

Clique com o botão direito no ícone, escolha **Uninstall…** e mova o app para o Lixo.

Se você já apagou o app, o programa auxiliar percebe e deixa o Mac dormir normalmente. Para remover tudo:

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## Bom saber

- **Calor.** Um MacBook fechado e trabalhando esquenta. Deixe-o ventilar sempre que puder e não o coloque em uma capa apertada enquanto um agente trabalha. O limite de temperatura é uma rede de segurança, não um plano.
- **Na tomada, ele não dorme nunca**, nem com a tampa aberta. A tela continua apagando normalmente. Para colocar em repouso um Mac ligado na tomada, pause o One Eye Open antes.
- **O que conta como trabalho.** O One Eye Open vê o horário da última mensagem nos registros do Claude Code e do Codex e a saída das tarefas em segundo plano do Claude Code.
  - Um comando que fica sem mostrar nada por mais tempo que o de inatividade é considerado encerrado. Se você faz builds longos, aumente esse tempo.
  - Um servidor de desenvolvimento que o Claude Code deixou em segundo plano conta como trabalho enquanto continuar gerando saída. Encerre-o antes de fechar a tampa na bateria.
  - Só as pastas padrão são observadas (`~/.claude`, `~/.codex`), não as que foram movidas com `CLAUDE_CONFIG_DIR` ou `CODEX_HOME`.
- **Outros agentes** ainda não são reconhecidos. Na tomada, isso não faz diferença.
- **Apps parecidos.** Use só um por vez. O One Eye Open devolve o ajuste de repouso ao valor correto a cada 5 segundos, exceto quando está pausado.
- **Um usuário por Mac.** O programa auxiliar observa os registros de quem o instalou.

## O que roda no seu Mac

Controlar o repouso exige permissões de administrador, então é bom saber o que você está instalando:

- **O programa auxiliar** ([helper.sh](../../helper/helper.sh)) é um único script de shell comentado, executado como root. A cada 5 segundos ele verifica a fonte de energia, a tampa, a bateria, a temperatura e, na bateria, os registros dos agentes. Ele muda dois ajustes, `pmset disablesleep` e o Modo Pouca Energia, e desfaz ambos quando para.
- **O app** é só o ícone e o menu. Ele grava suas escolhas em `~/.one-eye-open`, de onde o programa auxiliar as lê.
- **Nada sai do seu Mac.** Nenhuma das partes usa a rede. Dos registros dos agentes, só é lido o horário da última mensagem.
- **O registro** em `/var/log/one-eye-open.log` mostra quando e por que o repouso foi bloqueado ou permitido.

[Os testes](../../tests) rodam sem root e não mudam nada. Além disso, cada alteração é instalada, usada e removida em Macs limpos com macOS 15 e 26, com chip da Apple e Intel. Essas máquinas não têm tampa nem bateria, então o fechamento da tampa só foi testado manualmente, em um MacBook Pro.

## Alternativas

Existem muitos apps bons para isso. Se quiser timers ou ativação manual, experimente o [Insomnia](https://github.com/krishhgg/Insomnia). Se você usa outros agentes de programação, o [Double Shot](https://github.com/noahelhadedy/double-shot) reconhece mais deles.

## Sobre esta tradução

Esta tradução foi feita com IA, e a [versão em inglês](../../README.md) é a referência. Se algo soar errado, abra uma issue.

## Licença

[MIT](../../LICENSE)
