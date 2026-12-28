# Política de privacidad de OpenSnooze

<p align="center">
  <a href="../../PRIVACY.md">English</a>&nbsp; <a href="../bg/PRIVACY.md">Български</a>&nbsp; <a href="../de/PRIVACY.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../fr/PRIVACY.md">Français</a>&nbsp; <a href="../it/PRIVACY.md">Italiano</a>&nbsp; <a href="../ja/PRIVACY.md">日本語</a><br>
  <a href="../ko/PRIVACY.md">한국어</a>&nbsp; <a href="../pt/PRIVACY.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../ru/PRIVACY.md">Русский</a>&nbsp; <a href="../fi/PRIVACY.md">Suomi</a>&nbsp; <a href="../uk/PRIVACY.md">Українська</a>&nbsp; <a href="../zh-Hans/PRIVACY.md">简体中文</a>
</p>

[OpenSnooze](../README.es.md) · [Compatibilidad](COMPATIBILITY.md) · [Ayuda](SUPPORT.md)

> Traducción asistida por máquina. [Política publicada en inglés](https://opensnooze.app/privacy)

Esta política cubre la aplicación OpenSnooze y **opensnooze.app**. Las referencias a "este sitio web" y su pie de página se refieren a opensnooze.app.

OpenSnooze es una aplicación gratuita y de código abierto, desarrollada por la comunidad y creada por Cole Jelinek. No es necesario tener una cuenta de OpenSnooze. No vendemos sus datos, no mostramos anuncios y no rastreamos su actividad en otras aplicaciones ni sitios web.

**Sus informes permanecen en sus dispositivos a menos que elija compartirlos.** La aplicación puede enviar, de forma opcional, datos de uso y comentarios a opensnooze.app. Ninguna de estas funciones es necesaria para utilizar la aplicación.

<a name="your-reports-and-devices"></a>

## Sus informes y dispositivos

La gráfica PNG contiene datos de terapia sin fechas, nombres de equipos ni notas. El PDF conjunto incluye los nombres de los equipos. Si lo autorizas, las horas de sueño de Apple Salud se comparan con las valoraciones matutinas de hasta 90 días solo en la memoria del dispositivo.

Puede guardar información de varios dispositivos, comparar sus historiales y agregar notas y detalles del equipo. Su diario de sueño y el registro de equipos por dispositivo se almacenan en este dispositivo. Ambos están excluidos de las copias de seguridad, las exportaciones de informes, los comentarios y la sincronización cercana. Los informes utilizan la protección de archivos de Apple y la carpeta de informes está excluida de las copias de seguridad. OpenSnooze no guarda el número de serie de su dispositivo en el informe. Algunos archivos y actualizaciones en cola permanecen accesibles para la aplicación incluso cuando está bloqueada después del primer desbloqueo, lo que permite que ciertas funciones de fondo funcionen.

Para eliminar informes y recordatorios guardados, abra **Ajustes → Informes y archivos → Eliminar todos los informes y recordatorios**. Primero, desactive la sincronización cercana en ambos dispositivos y elimine los informes en cada uno. Una copia en otro dispositivo puede sincronizarse nuevamente. Ambas opciones de eliminación borran su diario, el registro de piezas, la actividad local y los registros del desarrollador, los recordatorios y los envíos pendientes. **Quitar** mantiene activas las funciones de Bluetooth y la compartición en vivo tal como están configuradas. **Quitar y dejar de compartir** también desactiva la monitorización y los envíos automáticos. Eliminar una máquina borra su registro de piezas y conserva las entradas del diario compartidas. Esto no borra la máquina, sus archivos originales, las exportaciones guardadas por separado ni las copias ya entregadas.

**Ajustes → Aspecto y bloqueo** Le permite requerir Face ID, Touch ID o el código de acceso del dispositivo. Esto protege la interfaz de la aplicación. Deja las conexiones en segundo plano, el Apple Watch, los widgets, los atajos, las notificaciones y las actividades en vivo bajo sus propios controles.

## Exportación de datos de la cuenta myAir e informes en formato PDF

El [ZIP de la cuenta de myAir](SUPPORT.md#myair-account-zip) puede contener datos personales, identificadores del dispositivo, notificaciones y otra información de salud, además de sus registros nocturnos. El [informe del tratamiento en PDF](SUPPORT.md#myair-sleep-therapy-pdf) puede incluir su nombre, fecha de nacimiento y el número de serie de su dispositivo. Mantenga ambos archivos en privado.

Este sitio web no acepta la subida de archivos. No incluya archivos ZIP, sus archivos individuales, el PDF ni capturas de pantalla de estos registros en sus comentarios. Si tiene un problema de importación, indíquenos qué formato utilizó, la versión de la aplicación y el mensaje de error.

Desde el archivo ZIP, OpenSnooze solo lee los registros nocturnos, los logros y las rachas almacenados en su dispositivo. Ignora otros archivos del archivo. Los identificadores de cuenta y los números de serie de los dispositivos no se incluyen en el historial guardado.

Para los archivos PDF, OpenSnooze guarda los resúmenes y las estimaciones diarias sin conservar el archivo PDF, su nombre, fecha de nacimiento o número de serie. Eliminar los informes en OpenSnooze deja sus descargas originales en la carpeta "Archivos".

## Las conexiones que usted elija

- **Bluetooth.** OpenSnooze puede leer los informes de los dispositivos AirSense 11 o Transcend Micro. La conexión a AirSense puede reemplazar otra conexión. La clave de AirSense se guarda en el llavero de este dispositivo. Elija **Olvidar emparejamiento** para eliminarla. La función opcional de "escucha" puede detectar cambios en la sesión y guardar los informes mientras la aplicación está en segundo plano. Cuando guardas una lectura por Bluetooth, OpenSnooze recuerda este Micro en este dispositivo. Si la última noche se registró con este Micro, la app busca noches completadas mientras está abierta. La opción «Sincronizar después de la terapia» permite volver a conectarse en segundo plano y guardar nuevas sesiones sin revisión. Un archivo local protegido conserva los informes hasta que desbloquees el dispositivo.
- **DreamStation 2 Bluetooth** · Los informes pueden incluir el número de sesión y los recuentos de eventos de cada periodo con mascarilla. El identificador Bluetooth y las posiciones de lectura permanecen en este dispositivo. No se guardan el número de serie ni el código de emparejamiento.
- **AirMini Bluetooth** · **Comprobar estado del equipo** Opcional. Se leen la versión y los ajustes para mostrar el estado actual. No se guarda nada.
- **Cámara y fotos.** El escaneo de un [Código de emparejamiento para Home Assistant](Guides/HomeAssistant.md#connect-once) y la visualización de una imagen del panel de control de AirMini se realizan en este dispositivo. OpenSnooze no sube estas imágenes. Enviar una captura de pantalla con comentarios es una opción independiente.
- **HMS-CPAP.** La aplicación realiza solicitudes de informes a través de HTTPS al servidor que usted especifique. El operador de ese servidor puede ver esas solicitudes.
- **Apple Health.** Con permiso, la aplicación lee las etapas del sueño para compararlas con los tiempos de terapia en este dispositivo. No escribe datos en la aplicación "Salud" ni incluye datos de "Salud" en informes, actualizaciones del hogar inteligente, conteos de uso ni registros. Revocar el permiso en la aplicación "Salud".
- **Sincronizar con iPhone y iPad.** Cuando esta función está activada en ambos dispositivos, todo el historial guardado de la máquina, incluyendo nombres, fechas, gráficos y lecturas, se transfiere directamente entre ellos a través de una conexión encriptada. Solo una clave de emparejamiento aleatoria utiliza iCloud Keychain. OpenSnooze no almacena registros de salud en iCloud. Después de la primera sincronización, puede habilitar las transferencias en segundo plano y, luego, permitir [sincronización con la pantalla bloqueada](Guides/Devices.md#sync-iphone--ipad) de forma independiente en cada dispositivo. Desactive estas opciones en **Ajustes → Sincronización iPhone y iPad**.

## Compartir datos con dispositivos domésticos inteligentes (opcional)

Abra **Ajustes → Casa inteligente** a [Agregar un destino](Guides/SmartHome.md#set-up-a-destination). Puede elegir diferentes dispositivos, eventos y lecturas para cada conexión. La aplicación envía los datos directamente a su webhook HTTPS o a un broker MQTT encriptado. La dirección y las credenciales se guardan en el llavero de este dispositivo. Mantenga los enlaces de emparejamiento, los códigos QR y los detalles del broker en privado.

Las actualizaciones nocturnas pueden incluir la fecha del informe, el estado parcial, la hora de envío, los minutos de terapia, la fuga, la puntuación, los eventos respiratorios por hora y el número de máscaras. Las actualizaciones también pueden identificar la fuente de la puntuación y cómo la aplicación gestionó una división de intervalo al mediodía. Otros ajustes pueden enviar cambios de sesión y conexión con sus respectivas horas, o datos en tiempo real como la presión, la fuga, la frecuencia respiratoria, el volumen tidal y la ventilación. La selección de máquinas individuales puede incluir un modelo y un identificador aleatorio específico para ese dispositivo. El [OpenSnooze integración](https://github.com/swiftyspiffy/hass-opensnooze) puede crear un dispositivo de Home Assistant para cada máquina identificada. Con la opción "Todas las máquinas", el dispositivo móvil recibe los valores aceptados más recientes. La aplicación excluye los números de serie de las máquinas y las muestras de Apple Health.

Por defecto, el uso compartido automático está desactivado. Los mensajes automáticos pendientes están protegidos en su dispositivo. Las actualizaciones de sesión y conexión caducan después de 90 segundos, y las actualizaciones nocturnas después de 24 horas. Las lecturas en tiempo real no se vuelven a intentar. Si activa la opción "Enviar después de cada guardado", los ajustes automáticos de AirSense se pueden guardar sin necesidad de confirmación, incluso cuando el dispositivo está bloqueado. La entrega puede retrasarse o no completarse. **Las pruebas utilizan datos de ejemplo, pero pueden activar funciones reales.**

Cualquier persona con acceso al servicio receptor puede ver o guardar estos detalles. Para dejar de compartir, desactive los interruptores o utilice **Olvidar conexión**. Para la detección MQTT, elimine primero los sensores. Elimine las copias en el destino por separado. Para revocar una URL de emparejamiento de Home Assistant, elimine la entrada del teléfono en "Dispositivos y servicios". Olvidar la información solo en el teléfono deja la URL activa. El historial del grabador y las copias de seguridad pueden conservar las lecturas. [Reemplazar una dirección de correo electrónico que no funciona y gestionar los datos almacenados](https://github.com/swiftyspiffy/hass-opensnooze/blob/main/SECURITY.md).

## Lo que otros pueden ver

En **Ajustes → De un vistazo**, puede elegir qué información compartir con los widgets, las funciones rápidas y el Apple Watch. El widget de puntuación puede mostrar la fecha, el uso, la puntuación, la fuente y el estado parcial. Los widgets detallados y el Apple Watch pueden mostrar resultados de hasta 14 días. Cuando desactive el uso compartido con el Apple Watch, confirme la acción o utilice "Borrar este Apple Watch" → "Borrar y pausar". Los widgets pueden conservar su última visualización hasta que se actualicen. Un acceso directo de Siri puede anunciar los resultados en voz alta después de la autenticación. [Elija qué pantallas pueden mostrar los resultados](Guides/Devices.md#apple-watch-widgets-and-shortcuts). Las actividades en vivo pueden mostrar la duración de la sesión. Las notificaciones locales pueden aparecer en la pantalla de bloqueo y en el Apple Watch. Revise su mensaje y **Mostrar mis datos** en la sección de Notificaciones.

Las exportaciones en formato CSV, JSON y PDF pueden contener información de salud no cifrada y nombres de los dispositivos. Usted decide dónde guardarlos y quién los recibe. Las copias compartidas se rigen por las propias políticas de privacidad y eliminación del servicio receptor.

## Conteo de uso opcional

La función de compartir está desactivada a menos que la active. Elija **No, gracias** para omitirla. Para desactivarla más tarde y borrar los conteos no enviados, vaya a **Ayuda y comentarios → Privacidad y uso compartido**.

Si acepta, la aplicación envía totales de lanzamientos, vistas previas de muestras, importaciones guardadas y errores, junto con la versión y la compilación de la aplicación. Las versiones más recientes también registran las vistas de pantallas seleccionadas y los tipos de errores, como problemas de conexión. La aplicación le solicitará permiso nuevamente antes de ampliar la información que comparte.

Las cuentas no incluyen datos de salud, nombres, identificadores de dispositivos, detalles de la máquina, horarios de eventos, mensajes de error reales ni comentarios. Mantenemos totales diarios durante un año. Sumamos el número de visualizaciones de pantalla y los tipos de errores en todas las versiones de la aplicación. No podemos separar la contribución de una persona de un total general.

<a name="diagnostics-and-feedback"></a>

## Diagnóstico y retroalimentación

La aplicación guarda localmente las 2.000 entradas de actividad más recientes para solucionar problemas de conexión y envío. Puede eliminarlas en **Conexión y actividad**. Para obtener más detalles, **Acerca de OpenSnooze → Solución de problemas** le permite grabar durante 15 minutos, una hora o 12 horas. Detenga la grabación anticipadamente utilizando el indicador de grabación. Hasta 2.000 pasos adicionales permanecen en su dispositivo hasta que se borran o son reemplazados por pasos más recientes. Detener una grabación no la envía.

Revise su mensaje antes de enviarlo. Solicitar una respuesta por correo electrónico es opcional y está desactivado por defecto. Con o sin respuesta por correo electrónico, puede incluir detalles técnicos, registros, capturas de pantalla y vídeos. Si solicita una respuesta, se guardará su dirección junto con todo lo que seleccione. Hasta 10 archivos adjuntos, incluidos hasta 2 vídeos de 15 segundos cada uno. Revisa la imagen y el sonido para evitar compartir información privada. Un registro seleccionado incluye todas las entradas elegibles conservadas en el momento de la revisión, incluso si el visor está filtrado. Las versiones actuales omiten las entradas de entrega de comentarios y muestran el tiempo transcurrido desde el primer evento incluido. Las versiones anteriores pueden incluir las horas del reloj. El tiempo, los tipos de conexión, los recuentos de procesamiento, los retrasos y los errores pueden revelar la duración de la sesión y el uso de la aplicación. Los registros no incluyen lecturas, contraseñas, direcciones de red ni códigos de emparejamiento. Los informes y los registros de salud no se adjuntan automáticamente.

Incluso sin una dirección de correo electrónico, sus palabras o imágenes podrían identificarle. Omita nombres, datos de contacto, contraseñas e información médica. Recorte también esta información de las capturas de pantalla. Una dirección de respuesta le vincula a su mensaje. Los informes más antiguos también pueden incluir archivos adjuntos con una dirección de correo electrónico. El [formulario web](https://opensnooze.app/feedback) acepta texto y una dirección de correo electrónico de respuesta opcional. Cole revisa las contribuciones para ofrecer soporte y mejoras. Una alerta privada enlaza a un nuevo informe sin el mensaje, el correo electrónico, la imagen o los registros. Los comentarios, los archivos adjuntos y las notas internas están programados para su eliminación después de 90 días y pueden ser eliminados antes.

Para solicitar acceso, corrección o eliminación anticipada de sus datos, [contact Cole](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy) proporcione la fecha aproximada y el tema. No es necesario que vuelva a enviar sus datos de salud. Una solicitud sin información de contacto puede ser difícil de identificar. Borrar sus registros locales no elimina una solicitud ya enviada.

Los servicios que ayudan a operar OpenSnooze deben proteger los datos personales con el mismo nivel de seguridad. Los servicios a los que se conecta o a los que envía archivos son independientes. Revise sus políticas de privacidad antes de compartir información.

## Analítica web opcional

Google Analytics está desactivado a menos que seleccione **Permitir análisis** en el pie de página. Si acepta, Google recibe el nombre y la dirección de la página pública, la información del navegador y del dispositivo, y su dirección IP cuando se conecta. Excluimos las cadenas de consulta, las entradas de formularios, los informes de la aplicación y las páginas de administración. Google utiliza cookies de análisis propias para reconocer las visitas repetidas. Las funciones de publicidad están desactivadas.

Recordamos su elección durante 180 días a través de una cookie de preferencias propia. Seleccione **Cambiar → Manténgase alejado** en el pie de página para desactivar la analítica y eliminar esas cookies de analítica. Esta opción es independiente de la función de compartir los datos de uso dentro de la aplicación.

## Este sitio web y el servicio de soporte

El formulario de retroalimentación carga Cloudflare Turnstile para detectar spam utilizando información del navegador y la red. El área de administración privada utiliza cookies de inicio de sesión. La demostración utiliza datos simulados y se ejecuta localmente en su navegador. No hay opción de subida de informes. Cloudflare y el servidor de alojamiento procesan detalles de las solicitudes, como su dirección IP y la página solicitada. Cloudflare también mide el tráfico y los errores de red para el funcionamiento del servicio.

Si [envíenos un correo electrónico](mailto:swiftyspiffy@gmail.com?subject=OpenSnooze%20privacy), recibimos su dirección de correo electrónico y su mensaje para poder responderle. Por favor, no incluya información médica, informes ni códigos de emparejamiento.
