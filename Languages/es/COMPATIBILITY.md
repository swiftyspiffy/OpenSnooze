# Compatibilidad con OpenSnooze

<p align="center">
  <a href="../../COMPATIBILITY.md">English</a>&nbsp; <a href="../bg/COMPATIBILITY.md">Български</a>&nbsp; <a href="../de/COMPATIBILITY.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../fr/COMPATIBILITY.md">Français</a>&nbsp; <a href="../it/COMPATIBILITY.md">Italiano</a>&nbsp; <a href="../ja/COMPATIBILITY.md">日本語</a><br>
  <a href="../ko/COMPATIBILITY.md">한국어</a>&nbsp; <a href="../pt/COMPATIBILITY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/COMPATIBILITY.md">Русский</a>&nbsp; <a href="../fi/COMPATIBILITY.md">Suomi</a>&nbsp; <a href="../uk/COMPATIBILITY.md">Українська</a>&nbsp; <a href="../zh-Hans/COMPATIBILITY.md">简体中文</a>
</p>

[OpenSnooze](../README.es.md) · [Guías](Guides/README.md) · [Ayuda](SUPPORT.md) · [Privacidad](PRIVACY.md)

Necesita un iPhone o un iPad con iOS o iPadOS 18 o versiones posteriores. La aplicación opcional para Apple Watch requiere un iPhone emparejado y watchOS 11 o versiones posteriores. Para probar la aplicación sin un dispositivo, seleccione **Ver noches de ejemplo** en la pantalla de bienvenida.

## ¿Qué dispositivos puedo utilizar?

### ResMed AirSense 11

[Conectar mediante Bluetooth](Guides/Machines.md#airsense-11-pairing) Permite visualizar datos de hasta 14 días de forma continua o guardar automáticamente los datos de cada noche. Las actualizaciones de la sesión en tiempo real están disponibles mientras está conectado.

**¿Ya está utilizando myAir o Home Assistant a través de Bluetooth?** Emparejar su dispositivo AirSense 11 con OpenSnooze podría reemplazar esa conexión. La simple exploración no la modifica. Para mantener su conexión emparejada, importe un archivo o utilice su servidor HMS-CPAP existente.

Los resúmenes de AirSense 11 incluyen información sobre el uso, los intervalos de la mascarilla, la presión, las fugas y los eventos por hora, cuando estén disponibles. OpenSnooze puede [estimar una puntuación](Guides/Nights.md#opensnooze-estimate) obtener información de estas lecturas. Para recopilar gráficos durante futuras sesiones, active **Lecturas en directo** y **Guardar gráficos nocturnos**.

### Philips DreamStation 2

[Bluetooth experimental](Guides/Machines.md#dreamstation-2) · Puedes leer las sesiones finalizadas en el iPhone, el iPad o el Mac. La función es experimental y no muestra datos en tiempo real. Emparejar puede reemplazar la conexión con DreamMapper u otro dispositivo. Puede buscar sin emparejar.

Se necesitan resúmenes de las sesiones. Los detalles son opcionales. Un registro de cumplimiento no compatible detiene la lectura.

### Transcend Micro

[Lea los registros de sesiones completadas a través de Bluetooth](Guides/Machines.md#getting-data-in) después de la terapia. El firmware de su dispositivo determina qué datos están disponibles. Las actualizaciones en tiempo real de las sesiones no están disponibles.

### ResMed AirMini

Las muestras de fuga de un minuto por Bluetooth se convierten de L/s a L/min. Compara la misma noche con el informe original. Los archivos JSON sin unidades se siguen interpretando en L/min.

[Importar registro de uso](Guides/Machines.md#experimental-usage-log) El archivo puede contener números de serie y se lee en el dispositivo. Admite hasta 30 fechas. Solo se ha probado con datos simulados.

[Importar una captura de pantalla del panel de control en inglés](Guides/Machines.md#airmini), introduzca los valores manualmente o utilice un archivo JSON de airmini-sync. En el iPhone y el iPad puede probar la lectura del AirMini por Bluetooth después de la terapia si iOS permite el acceso. No hay datos en directo.

### HMS-CPAP y CpapDash

[Conéctese a su servidor a través de HTTPS](Guides/Machines.md#getting-data-in) Permite acceder a hasta 365 resúmenes diarios y 90 noches con datos detallados. Las actualizaciones en tiempo real solo funcionan mientras **Ver esta sesión** está abierto y la pantalla está activa.

<a name="which-files-can-i-open"></a>

## ¿Qué tipos de archivos puedo abrir?

Elija **Importar desde Archivos** en la pantalla de bienvenida o en la sección **Ajustes → Informes y archivos**. Verifique las fechas y la máquina de destino antes de guardar.

- **[ZIP de la cuenta de myAir](SUPPORT.md#myair-account-zip)** Incluye resúmenes nocturnos, puntuaciones, conteo de máscaras, logros y tasas disponibles de fugas y eventos respiratorios. No incluye los tiempos individuales de cada evento.
- **[Informe de tratamiento de myAir en PDF](SUPPORT.md#myair-sleep-therapy-pdf)** Incluye resúmenes impresos. OpenSnooze estima hasta 365 días de uso y 30 días de eventos por hora a partir de los gráficos. Utilice el archivo PDF original de una página en inglés.
- **[myAir JSON](Guides/Machines.md#getting-data-in)** Importa los datos nocturnos en informes compatibles de la versión 1.
- **[AirMini JSON](Guides/Machines.md#airmini)** Un archivo de "airmini-sync" `sleep_data.json` puede incluir información como los tiempos de sesión, los eventos respiratorios, la presión y las fugas.
- **[JSON o CSV de OpenSnooze](Guides/Daily.md#backup-and-restore)** Restaura un informe guardado, mostrando los detalles disponibles a partir de un archivo JSON o los totales diarios a partir de un archivo CSV. El archivo PDF de la cita es para compartir.

## ¿Qué más puedo conectar?

- [Apple Health](Guides/Daily.md#sleep-stages) Agrega las etapas del sueño a una noche guardada cuando los horarios se superponen. No puede generar un informe de CPAP por sí solo.
- [Sincronización cercana](Guides/Devices.md#sync-iphone--ipad) Permite que un iPhone y un iPad compartan informes guardados sin necesidad de conectar ambos dispositivos a la misma máquina.
- [Home Assistant](Guides/HomeAssistant.md) y [MQTT, Node-RED y n8n](Guides/Workflows.md) pueden recibir lecturas o eventos seleccionados. Los eventos en vivo requieren una fuente de transmisión en tiempo real. La entrega puede sufrir retrasos o no completarse.

Para otros modelos o tipos de archivo, toque **Solicitar** debajo de **Dispositivos compatibles** o **Apps y archivos compatibles** en la pantalla de bienvenida. Para obtener ayuda específica para su dispositivo, consulte el [manuales del fabricante](Guides/Hardware.md).
