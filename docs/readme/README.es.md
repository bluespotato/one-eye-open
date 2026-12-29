<p align="center"><img src="../images/icon.png" width="128" alt=""></p>
<h1 align="center">One Eye Open</h1>
<p align="center">Cierra tu MacBook. Sigue trabajando cuando debe y duerme cuando no.<br>
Gratis y de código abierto.</p>
<p align="center"><a href="../../README.md">English</a> ·
<a href="README.zh-CN.md">简体中文</a> ·
<a href="README.zh-TW.md">繁體中文</a> ·
<a href="README.ja.md">日本語</a> ·
<a href="README.ko.md">한국어</a> ·
<b>Español</b> ·
<a href="README.fr.md">Français</a> ·
<a href="README.de.md">Deutsch</a> ·
<a href="README.pt-BR.md">Português (Brasil)</a> ·
<a href="README.ru.md">Русский</a></p>

One Eye Open es una pequeña app de la barra de menús para MacBook. No hay nada que activar ni temporizadores que ajustar. Mira cómo recibe energía tu Mac y decide por sí sola:

| | Con la tapa cerrada |
|---|---|
| **Conectado a la corriente** | No se duerme. Las descargas, las compilaciones y los agentes de programación siguen, y puedes acceder al Mac a distancia. |
| **Con batería** | Solo sigue despierto mientras [Claude Code](https://claude.com/claude-code) o [Codex](https://openai.com/codex/) está trabajando, con la pantalla apagada y el modo de bajo consumo activado. Si el agente lleva 10 minutos sin actividad, se duerme. |

Con batería también se duerme si la carga baja del 20 % o si el Mac se calienta. Una vez dormido, sigue así hasta que abras la tapa o lo conectes a la corriente, así que no se despierta en la mochila.

<p align="center"><img src="../images/menu.png" width="606" alt="El menú y el submenú On Battery, con el límite de batería y el tiempo de inactividad"></p>

## Instalación

1. Descarga **One-Eye-Open-1.0.0.zip** desde la [última versión](https://github.com/bluespotato/one-eye-open/releases/latest) y ábrelo.
2. Arrastra **One Eye Open** a la carpeta **Aplicaciones**.
3. Ábrela. macOS la bloquea la primera vez; más abajo se explica qué hacer.
4. Haz clic en **Install** e introduce tu contraseña. Así se instala el programa auxiliar que controla el reposo.

Necesitas un MacBook con macOS 14 o posterior. Está probada en macOS 15, 26 y 27, pero no en 14. La app está en inglés.

### Primera apertura

La app no está certificada por Apple, porque eso requiere una cuenta de desarrollador de pago. Por eso macOS dice que no ha podido verificarla. Para abrirla de todos modos:

1. Cierra el mensaje con **Aceptar**.
2. Ve a **Ajustes del Sistema → Privacidad y seguridad** y baja hasta el final.
3. Junto al mensaje sobre One Eye Open, haz clic en **Abrir igualmente** y confirma con tu contraseña o Touch ID.

Solo hay que hacerlo una vez por descarga. Si lo prefieres, puedes compilarla tú.

### Compilarla tú

Necesitas Xcode o sus herramientas de línea de comandos (`xcode-select --install`).

```sh
git clone https://github.com/bluespotato/one-eye-open.git
cd one-eye-open
./build.sh
open build
```

Después, arrastra la app a Aplicaciones. Una app que has compilado tú no se bloquea.

## Uso

**Haz clic** en el icono para pausar o reanudar. **Haz clic con el botón derecho** para ver el estado y las opciones.

| Icono | Significado |
|---|---|
| <img src="../images/state-active.png" width="64" alt="MacBook con un rayo"> | Conectado a la corriente. No se duerme con la tapa cerrada. |
| <img src="../images/state-batteryAwake.png" width="64" alt="MacBook con destellos"> | Con batería y un agente trabajando. No se duerme con la tapa cerrada. |
| <img src="../images/state-armed.png" width="64" alt="MacBook"> | Con batería y ningún agente trabajando. Se duerme con normalidad. |
| <img src="../images/state-paused.png" width="64" alt="MacBook con una luna"> | En pausa. Se duerme con normalidad hasta que vuelvas a hacer clic, incluso después de reiniciar. |
| <img src="../images/state-stuckAwake.png" width="64" alt="MacBook con una señal de advertencia"> | El Mac no está haciendo lo que debería. Haz clic con el botón derecho para ver por qué. |
| <img src="../images/state-needsSetup.png" width="64" alt="MacBook con un engranaje"> | El programa auxiliar aún no está instalado. Haz clic para instalarlo. |

En **On Battery**, dentro del menú, puedes cambiar el límite de batería y el tiempo de inactividad, o desactivar que siga despierto con batería.

**Quit** solo quita el icono; el programa auxiliar sigue funcionando. Para detenerlo, ponlo en pausa o desinstálalo.

### Dispositivos conectados

Un disco externo puede seguir gastando energía mientras el Mac duerme. En el MacBook Pro donde se creó esta app, un SSD consumía unos 0,9 W en reposo, lo que gastó entre el 7 y el 8 % de la batería en seis horas.

Por eso, cuando algo conectado por USB-C consume energía, el menú muestra cuánto. Si vas a cerrar la tapa con batería, expulsa el disco y desconéctalo antes. La cifra es el consumo de este momento; en reposo puede ser menor. No todos los Mac la ofrecen, y entonces esa línea no aparece.

### Desinstalar

Haz clic con el botón derecho en el icono, elige **Uninstall…** y traslada la app a la Papelera.

Si ya has borrado la app, el programa auxiliar lo detecta y deja que el Mac se duerma con normalidad. Para eliminarlo por completo:

```sh
sudo launchctl bootout system/io.github.bluespotato.one-eye-open.helper
sudo rm -r "/Library/Application Support/One Eye Open" /Library/LaunchDaemons/io.github.bluespotato.one-eye-open.helper.plist /var/log/one-eye-open.log
```

## Conviene saber

- **Calor.** Un MacBook cerrado que trabaja se calienta. Deja que le dé el aire siempre que puedas y no lo metas en una funda ajustada mientras trabaja un agente. El límite de temperatura es una red de seguridad, no un plan.
- **Conectado a la corriente no se duerme nunca**, tampoco con la tapa abierta. La pantalla se apaga como siempre. Para dormir un Mac conectado, pausa antes One Eye Open.
- **Qué cuenta como trabajar.** One Eye Open mira la hora del último mensaje en los registros de Claude Code y Codex, y la salida de las tareas en segundo plano de Claude Code.
  - Un comando que no muestra nada durante más tiempo que el de inactividad se da por terminado. Si haces compilaciones largas, aumenta ese tiempo.
  - Un servidor de desarrollo que Claude Code dejó en segundo plano cuenta como trabajo mientras siga mostrando salida. Detenlo antes de cerrar la tapa con batería.
  - Solo se vigilan las carpetas predeterminadas (`~/.claude`, `~/.codex`), no las que se han movido con `CLAUDE_CONFIG_DIR` o `CODEX_HOME`.
- **Otros agentes** todavía no se reconocen. Con el Mac conectado a la corriente, da igual.
- **Apps parecidas.** Usa solo una a la vez. One Eye Open devuelve el ajuste de reposo a su valor correcto cada 5 segundos, salvo cuando está en pausa.
- **Un usuario por Mac.** El programa auxiliar vigila los registros de quien lo instaló.

## Qué se ejecuta en tu Mac

Controlar el reposo requiere permisos de administrador, así que conviene que sepas qué instalas:

- **El programa auxiliar** ([helper.sh](../../helper/helper.sh)) es un único script de shell comentado que se ejecuta como root. Cada 5 segundos comprueba la corriente, la tapa, la batería, la temperatura y, con batería, los registros de los agentes. Cambia dos ajustes, `pmset disablesleep` y el modo de bajo consumo, y restablece ambos al detenerse.
- **La app** es solo el icono y el menú. Guarda tus opciones en `~/.one-eye-open`, donde las lee el programa auxiliar.
- **Nada sale de tu Mac.** Ninguna de las dos partes usa la red. De los registros de los agentes solo toma la hora del último mensaje.
- **El registro**, en `/var/log/one-eye-open.log`, indica cuándo y por qué se impidió o se permitió el reposo.

[Las pruebas](../../tests) se ejecutan sin root y no cambian nada. Además, cada cambio se instala, se usa y se elimina en equipos Mac limpios con macOS 15 y 26, con chip de Apple y con Intel. Esos equipos no tienen tapa ni batería, así que el cierre de la tapa solo se ha probado a mano, en un MacBook Pro.

## Alternativas

Hay muchas apps buenas para esto. Si quieres temporizadores o activarla a mano, prueba [Insomnia](https://github.com/krishhgg/Insomnia). Si usas otros agentes de programación, [Double Shot](https://github.com/noahelhadedy/double-shot) reconoce más.

## Sobre esta traducción

Esta traducción se hizo con IA y la versión de referencia es la [inglesa](../../README.md). Si algo suena mal o es incorrecto, abre un issue.

## Licencia

[MIT](../../LICENSE)
