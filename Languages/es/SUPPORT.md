# Ayuda de OpenSnooze

<p align="center">
  <a href="../../SUPPORT.md">English</a>&nbsp; <a href="../bg/SUPPORT.md">Български</a>&nbsp; <a href="../de/SUPPORT.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../fr/SUPPORT.md">Français</a>&nbsp; <a href="../it/SUPPORT.md">Italiano</a>&nbsp; <a href="../ja/SUPPORT.md">日本語</a><br>
  <a href="../ko/SUPPORT.md">한국어</a>&nbsp; <a href="../pt/SUPPORT.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/SUPPORT.md">Русский</a>&nbsp; <a href="../fi/SUPPORT.md">Suomi</a>&nbsp; <a href="../uk/SUPPORT.md">Українська</a>&nbsp; <a href="../zh-Hans/SUPPORT.md">简体中文</a>
</p>

[OpenSnooze](../README.es.md) · [Compatibilidad](COMPATIBILITY.md) · [Guías](Guides/README.md) · [Privacidad](PRIVACY.md)

Para obtener ayuda paso a paso dentro de la aplicación, abra **Ajustes → Guías**. Si aún se encuentra en la pantalla de bienvenida, toque **Ayuda y comentarios**.

## Buscar una noche que falta

1. Abra **Ajustes → Dispositivos → Mostrar noches de** y seleccione **Todos los dispositivos**.
2. Verifique la fecha en la que se acostó, así como la fecha en la que se despertó. Una sesión que continuó después del mediodía podría aparecer como una noche registrada con la fecha anterior.
3. Para AirSense 11, espere hasta que la terapia se haya detenido. Abra **Ajustes → Dispositivos → AirSense 11**, toque **Leer los últimos 14 días**, revise las fechas y toque **Guardar noches**.

[Verifique la última guardado exitoso](Guides/Daily.md#missing-night) · [Configure los guardados automáticos](Guides/Machines.md#airsense-11-pairing) · [Sincronizar un iPhone y un iPad](Guides/Devices.md#sync-iphone--ipad)

## Conectar un dispositivo

- **AirSense 11.** Toque **Buscar mi AirSense** y seleccione su dispositivo. La conexión por Bluetooth puede reemplazar una conexión Bluetooth existente. Si decide cambiar, introduzca los cuatro dígitos que aparecen en el dispositivo, incluyendo cualquier cero inicial. [Ayuda para el emparejamiento](Guides/Machines.md#airsense-11-pairing)
- **Transcend Micro.** Después de la terapia, cierre MySleepDash y deje el dispositivo conectado a la corriente. Si la luz es verde, significa que otro dispositivo está conectado. Si la luz es blanca, presione brevemente el botón de Bluetooth. Cuando la luz se ponga azul, toque **Buscar mi Micro**. [Verifique las opciones de conexión](COMPATIBILITY.md#transcend-micro)
- **AirMini.** Primero, sincronice con la aplicación AirMini. Seleccione una fecha en su panel principal, tome una captura de pantalla que muestre la puntuación y las cuatro filas, y luego elija **AirMini** en OpenSnooze. [Revisar y guardar una noche de datos](Guides/Machines.md#airmini)
- **HMS-CPAP o CpapDash.** Utilice la dirección HTTPS directa del servidor con un certificado en el que su dispositivo confíe. Las redirecciones y los enlaces de "Home Assistant ingress" no funcionarán. [Instrucciones de importación](Guides/Machines.md#getting-data-in)

## Importar un informe de myAir

<a name="myair-account-zip"></a>

### ZIP de la cuenta de myAir

Solicite una copia de sus datos de cuenta desde myAir. Guarde el archivo ZIP original en la carpeta "Archivos" y déjelo comprimido. En OpenSnooze, seleccione **Ajustes → Informes y archivos → Importar desde Archivos**, seleccione el archivo ZIP y revise las fechas. Si el archivo está dañado o protegido con contraseña, solicite una nueva exportación.

<a name="myair-sleep-therapy-pdf"></a>

### Informe de tratamiento de myAir en PDF

En un navegador, inicie sesión en myAir y abra **Biblioteca → Informe de terapia para el sueño**. Guarde el archivo PDF original de una sola página en la carpeta "Archivos". Seleccione **Importar desde Archivos** en OpenSnooze. Los escaneos, las capturas de pantalla, las copias reimpresas y los archivos PDF protegidos no funcionarán.

**¿Ha seleccionado el archivo incorrecto?** Utilice **Ajustes → Informes y archivos → Deshacer última importación** antes de cerrar la aplicación o modificar los registros de la máquina guardados. [Consulte qué incluye cada formato](COMPATIBILITY.md#which-files-can-i-open)

## Obtenga ayuda con una función

- [Comprenda la puntuación nocturna y los gráficos](Guides/Nights.md)
- [Elegir los datos de mi notificación matutina](Guides/Daily.md#morning-notification)
- [Conectar con Home Assistant](Guides/HomeAssistant.md#connect-once) o [resolver problemas cuando se omite una tarea programada](Guides/HomeAssistant.md#trace-a-missed-routine)
- [Verifique la configuración de Tailscale cuando Home Assistant se abre, pero no se muestran las actualizaciones](Guides/HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing)
- [Cambie el idioma de la aplicación o haga que el texto sea más fácil de leer](Guides/Devices.md#appearance)
- [Realizar una copia de seguridad o restaurar mis informes](Guides/Daily.md#backup-and-restore)
- [Compartir el control y eliminar los datos guardados](PRIVACY.md#your-reports-and-devices)

## Contacte con el desarrollador

Después de un error, seleccione **Ayuda y comentarios → Enviar comentarios** o toque **Reportar este problema**. Incluya la versión de la aplicación, lo que intentó y lo que sucedió. También puede utilizar [formulario de comentarios](https://opensnooze.app/feedback) o enviar un correo electrónico a [swiftyspiffy@gmail.com](mailto:swiftyspiffy@gmail.com).

**Mantenga su información personal privada.** No incluya detalles de salud, informes, números de serie, contraseñas, códigos de emparejamiento ni direcciones de webhook. Evite publicar registros o capturas de pantalla en problemas públicos de GitHub.

Con o sin respuesta por correo electrónico, puede incluir detalles técnicos, registros, capturas de pantalla y vídeos. Si solicita una respuesta, se guardará su dirección junto con todo lo que seleccione. Hasta 10 archivos adjuntos, incluidos hasta 2 vídeos de 15 segundos cada uno. Revisa la imagen y el sonido para evitar compartir información privada. [registros opcionales](Guides/Privacy.md#help-and-feedback) [Cómo se gestionan los comentarios](PRIVACY.md#diagnostics-and-feedback)
