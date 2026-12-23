# Conexiones con el hogar inteligente

[Todas las guías](README.md) · [Home Assistant](#local-home-assistant-integration) · [MQTT](#mqtt-and-home-assistant-discovery) · [Webhooks](#other-webhooks) · [Eventos de prueba](#test-events) · [Formato del mensaje](#message-format)

<a name="set-up-a-destination"></a>

## Configure un destino

> [!IMPORTANT]
> **¿Está utilizando Tailscale con Home Assistant?** La aplicación Home Assistant puede funcionar incluso cuando las actualizaciones de OpenSnooze están bloqueadas. Abra **Ajustes → Dispositivos y servicios → OpenSnooze → engranaje junto a tu dispositivo → Permitir dispositivos Tailscale**. Elija **Emparejar y verificar la conexión** para aprobar su iPhone o iPad sin tener que buscar su dirección IP. [Siga los pasos](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing).

**¿Reinstalando?** Una instalación nueva detiene el envío automático y la monitorización de AirSense, incluso si el emparejamiento o los destinos permanecen en el llavero. Revise cada destino y active los eventos que desee. Una actualización normal conserva sus preferencias.

**¿Está actualizando desde una conexión HTTP local?** [Actualizar el destino](HomeAssistant.md#secure-address) Antes de confiar en sus rutinas matutinas o nocturnas. Ahora, cada webhook requiere HTTPS, y los brokers requieren MQTTS.

Elija **Ajustes → Casa inteligente** o **Ayuda y comentarios → Casa inteligente** en la pantalla de bienvenida. Agregue tantos destinos como sea necesario. Seleccione cada uno para elegir sus propios eventos y lecturas. Use **Editar nombre o dirección** para renombrarlo o reemplazar el receptor. Renombrar conserva las actualizaciones pendientes. Cambiar la dirección o las credenciales borra las actualizaciones pendientes y mantiene sus opciones de configuración. Cambiar un broker MQTT requiere ingresar sus credenciales nuevamente. Comience con **Home Assistant** para una rutina, **MQTT** para los sensores del panel de control, o **Otras conexiones** para un receptor JSON. No se requiere ningún nuevo emparejamiento Bluetooth ni integración personalizada.

1. Guarde el destino. Por defecto, el envío automático está desactivado. **Eventos de prueba → Prueba de conexión** envía una prueba sencilla sin datos. Revise primero las acciones de recepción.
2. Seleccione el uso, el AHI (Índice de Apnea-Hipopnea), la fuga, la puntuación o el número de máscaras. **Revisar y enviar la última noche** muestra el destino y los valores antes de enviar. La biblioteca de ejemplos se guarda en el dispositivo.
3. Opcionalmente, active **Enviar después de cada guardado**. Puede omitir las transmisiones manuales individuales durante la revisión de la importación. AirSense automático guarda las transmisiones sin solicitar confirmación. Esto publica la fecha de informe más reciente junto con los datos en el informe guardado, incluyendo al guardar una importación manual de datos históricos anteriores. Omite un día provisional vacío y no envía nada si todas las lecturas seleccionadas están ausentes. El último resultado automático idéntico se suprime. Un resultado modificado puede ser enviado nuevamente.
4. **Sesión iniciada** y **Sesión finalizada** funcionan de forma independiente de la configuración de notificaciones. Requieren un monitoreo en tiempo real en AirSense 11 o HMS-CPAP. La primera observación: una desconexión y una reconexión no activan eventos. Un iPhone que esté desconectado o suspendido puede no detectar un cambio. Los resultados se intentan automáticamente hasta por 24 horas, y los eventos de la sesión durante 90 segundos. Los nuevos cambios en la sesión reemplazan a los antiguos. La entrega depende de que iOS conceda tiempo de ejecución. Utilice estos eventos solo para rutinas de conveniencia.

## Dispositivos, filtros de inicio y historial de entregas

- [Seleccione únicamente su dispositivo para uso doméstico](HomeAssistant.md#keep-home-routines-off-when-traveling) debajo de **Casa inteligente → El destino → Dispositivos**. Puede permitir el inicio y la detención por separado. Active cada evento en el destino y luego elija qué dispositivos pueden enviarlo. Con el filtro activado, una vista combinada no se puede enviar manualmente. Guarde un primer informe para que un dispositivo importado pueda seleccionarse. Las sesiones en vivo de HMS tienen una única fuente separada.
- Las ubicaciones existentes omiten los ID de los dispositivos hasta que usted active esta función. Las fuentes seleccionadas envían un `machine_id` aleatorio y específico para cada ubicación, y un `machine_type`. El [Integración con Home Assistant](https://github.com/swiftyspiffy/hass-opensnooze) puede crear dispositivos separados a partir de eventos reales. Los temas MQTT no se modifican. Los receptores pueden ramificarse en función de estos campos. Editar una dirección modifica los ID. Cambiar las opciones de compartición borra las entregas pendientes para esa ubicación.
- **Filtro de despertar** Opcionalmente, limita **Sesión finalizada** a una ventana de tiempo local y a una duración de sesión observada. Utilice un receptor dedicado para las rutinas matutinas si otro receptor necesita registrar cada evento. Filtrar un evento puede dejar activo un sensor de inicio/parada emparejado. Puede aplicar un filtro similar de forma independiente a una alerta de fin de sesión o a un resumen retrasado.
- **Permitir una pausa de** Se aplica a cada alerta y destino. Reanudar a tiempo cancela la parada pendiente. Una parada confirmada utiliza la hora de parada original para el período de activación. Un retraso requiere una nueva lectura y puede perderse durante la suspensión. Déjelo en **Sin retraso** para eventos inmediatos.
- **Casa inteligente → Simulador de automatización** Muestra una vista previa de lo que OpenSnooze enviaría para una noche guardada, utilizando su configuración actual. No se envía ningún evento. Asume un monitoreo ininterrumpido y un guardado después de la terapia. Home Assistant y otros receptores aplican sus propias reglas por separado.
- **Casa inteligente → Historial de automatización** muestra los cambios recientes en las sesiones, los envíos omitidos, los intentos, los reintentos y los resultados. Filtre por destino para solucionar problemas. Un recibo confirma la entrega. Verifique el registro del receptor para conocer la acción real realizada.

<a name="test-events"></a>

## Eventos de prueba

Para abrir un destino guardado, toque **Eventos de prueba**, luego elija un ejemplo y revise su destino y sus datos. Toque **Envía el evento de prueba** para enviarlo una sola vez. Puede realizar una prueba de conexión, conectarse o desconectarse, iniciar o finalizar una sesión, enviar una captura instantánea en tiempo real, o enviar una parte de la noche, la noche completa o una noche con fuga total. Los ejemplos de noche utilizan la fecha de ayer. Los ejemplos utilizan datos inventados, incluso cuando el uso compartido está desactivado. Nunca leerán sus informes, guardarán una noche, cambiarán su configuración ni ingresarán en la cola de modo sin conexión.

**Las pruebas pueden activar acciones reales y sobrescribir los valores de los sensores.** Utilice un destino de prueba separado si desea proteger el historial existente. El mensaje utiliza el nombre de evento y el tema MQTT estándar, con `simulated: true` y un nuevo ID de evento. Las automatizaciones de webhook pueden filtrar según esta bandera. La integración actual de Home Assistant trata ejemplos como eventos reales. Pruebe con una noche parcial antes de la noche completa, ya que Home Assistant omite las noches más antiguas e ignora las actualizaciones parciales para una fecha completada. Verifique los sensores o el registro de automatización del receptor para confirmar qué se ejecutó.

<a name="home-assistant-webhooks"></a>

## Webhooks de Home Assistant

Cree una automatización con [Webhook trigger](https://www.home-assistant.io/triggers/webhook/), dejando activadas las opciones de "POST" y "acceso local", y luego copie la URL HTTPS completa de la automatización y péguela en OpenSnooze. Cada ID de webhook pertenece a una única automatización. Utilice `trigger.json.event_type` para elegir las acciones. Verifique el registro de la automatización después de realizar las pruebas. Las automatizaciones directas pueden devolver un código HTTP 200 incluso cuando se están ejecutando, igual que la respuesta que Home Assistant envía para un webhook bloqueado o desconocido. OpenSnooze muestra **Entrega no confirmada** y no intentará automáticamente volver a enviar esa respuesta.

Para un receptor preconfigurado, utilice [HomeAssistant.yaml](../../../Examples/HomeAssistant.yaml) en **Edita en YAML** en una nueva automatización. Reemplace el marcador de posición con un ID privado y generado aleatoriamente antes de guardar. Una prueba crea una notificación de Home Assistant. Otros mensajes activan el evento local `opensnooze_data`. En una segunda automatización, utilice un disparador de evento para `opensnooze_data` con datos de evento `{"type":"session_started"}`, por ejemplo, para atenuar una luz. Los resultados nocturnos están disponibles en `trigger.event.data.result`.

<a name="local-home-assistant-integration"></a>

## Integración local con Home Assistant

El [OpenSnooze integración](https://github.com/swiftyspiffy/hass-opensnooze) crea un webhook local, entidades de dispositivo y evento, sensores binarios de terapia y conectividad, lecturas en tiempo real y sensores nocturnos. No se necesita una segunda conexión Bluetooth.

**¿Se perdió una noche de uso?** Con la versión de integración 0.4.0 o posterior, seleccione **Reproducir noche anterior** en su destino guardado. [Guarde las sesiones grabadas en el calendario o ejecute ahora mismo las rutinas en vivo](HomeAssistant.md#recover-a-missed-night). La reproducción de eventos en vivo está desactivada de forma predeterminada. Si la activa, deberá confirmar la reproducción.

La integración confirma las actualizaciones aceptadas con el código HTTP 204. Si ve **Entrega no confirmada** o [Verifique la conexión, las opciones de Tailscale y Home Assistant Link](HomeAssistant.md#when-home-assistant-opens-but-updates-are-missing) antes de enviar de nuevo.

Si es la primera vez que conecta, [Instale la integración](https://github.com/swiftyspiffy/hass-opensnooze#install) primero en Home Assistant.

1. En Home Assistant, abra **Ajustes → Dispositivos y servicios → OpenSnooze**. Seleccione el icono de engranaje junto a su iPhone o iPad, y luego **Mostrar código de emparejamiento**. El código también se muestra durante la configuración inicial. La integración 0.3.0 añade opciones opcionales de **Permitir dispositivos Tailscale** y **Home Assistant Cloud (Link)** en ese menú.
2. En OpenSnooze, abra **Ajustes → Casa inteligente → Home Assistant → Código de escaneo QR**. Apunte la cámara al código que se muestra en otra pantalla. Si está configurando el dispositivo en un solo aparato, copie y pegue la dirección en su lugar. El proceso de escaneo se realiza en el dispositivo. Solo se completa el campo de la dirección privada.
3. Verifique el destino y luego toque **Guardar conexión**. Complete la configuración en Home Assistant antes de enviar una prueba. Active ambos interruptores de cambio de sesión para el estado de la terapia. Los cambios de conexión y las lecturas en tiempo real tienen interruptores independientes.

La cola offline almacena hasta 64 actualizaciones automáticas por destino en un archivo de respaldo que no se incluye en la copia de seguridad y que está disponible después del primer desbloqueo. Cada reintento conserva su ID de evento. El uso compartido de la conexión envía el último enlace conocido cuando está habilitado y lo actualiza al detectar nuevas conexiones o después de cuatro horas de conexión continua. Las actualizaciones de la conexión se reintentan durante hasta 90 segundos, independientemente de los cambios de sesión. Solo se reintenta el último estado del enlace. Un nuevo proceso espera una nueva detección de Bluetooth. Las transmisiones manuales, las capturas instantáneas en vivo, las pruebas y la configuración del sensor son intentos únicos. Cambiar las opciones de uso compartido de un destino o eliminarlo borra su cola. Un receptor puede procesar una solicitud incluso si la respuesta se pierde, por lo que es necesario eliminar duplicados basándose en el ID de evento antes de ejecutar acciones.

<a name="mqtt-and-home-assistant-discovery"></a>

## Descubrimiento mediante MQTT e integración con Home Assistant

Conéctese a un servidor intermediario (broker) encriptado, como `mqtts://broker.example.com:8883`. Confirme el puerto TLS con el operador del servidor intermediario. Utilice una cuenta dedicada. **MQTT Detalles** muestra el tema (topic) aleatorio asignado a esta conexión. Conceda a la cuenta permisos de publicación solo a esos temas y, si es necesario, a su tema de descubrimiento.

Para Home Assistant, conecte el [Integración con MQTT](https://www.home-assistant.io/integrations/mqtt/) al mismo broker con el descubrimiento habilitado en el prefijo predeterminado. Seleccione **Agregar o actualizar sensores** una vez, espere a que aparezca el dispositivo OpenSnooze y luego envíe un registro nocturno. Ocho sensores proporcionan información sobre la fecha de registro, el estado parcial, el uso, el AHI (Índice de Apnea-Hipopnea), la fuga, la fuga total, la puntuación y el número de máscaras. Actualice el descubrimiento después de cambiar la configuración en vivo o el uso compartido de la conexión para agregar los sensores correspondientes. Un componente [entidad de evento](https://www.home-assistant.io/integrations/event.mqtt/) separado muestra los cambios de sesión. Las lecturas faltantes se marcarán como desconocidas. Los sensores caducan después de 48 horas sin una actualización.

- Los resultados utilizan `opensnooze/<channel>/night`, los cambios en la sesión utilizan `opensnooze/<channel>/session`, las instantáneas en tiempo real utilizan el sufijo "live", los cambios en la conexión utilizan el sufijo "connection" y las comprobaciones de conexión utilizan `opensnooze/<channel>/test`. Los mensajes utilizan QoS 1 sin retención. Los suscriptores deben estar conectados. Las automatizaciones deben ser tolerantes a las entregas duplicadas.
- Solo se conserva la descripción del dispositivo en `homeassistant/device/opensnooze_<channel>/config`. Elija **Eliminar sensores** antes de cerrar la aplicación si desea eliminar esa configuración. Esto no borra el historial registrado por los usuarios.

<a name="other-webhooks"></a>

## Otros webhooks

Utilice un punto de acceso HTTPS JSON POST privado que responda con un código HTTP 2xx. Para [Node-RED](https://cookbook.nodered.org/http/post-json-data-to-a-flow), importe [Node-RED.json](../../../Examples/Node-RED.json), reemplace la ruta de marcador de posición con un valor aleatorio extenso, restrinja el acceso a la red y luego implemente. Las salidas del interruptor son, en este orden: noche, inicio, fin, prueba, conexión y en vivo. Solo la salida de prueba tiene un nodo de depuración, que muestra únicamente el nombre del evento.

### n8n

1. Importar [n8n.json](../../../Examples/n8n.json). Abrir **Reciba OpenSnooze**, reemplazar el marcador de posición en la ruta con un valor aleatorio extenso y restringir el acceso a clientes confiables. Cualquier persona que conozca una URL de webhook accesible puede activarla.
2. Publique el flujo de trabajo. Copie el enlace HTTPS [URL de producción](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.webhook/) y péguelo en **Ajustes → Casa inteligente → Otras conexiones**. Guarde y seleccione **Eventos de prueba → Prueba de conexión**.
3. Conecte sus acciones después de **Night saved**, **Sesión iniciada**, **Sesión finalizada**, **Conexión modificada** o **Lecturas en directo**. Deje **Prueba recibida** separado. Lea valores como `$json.body.usage_minutes` desde la entrada y verifique que cada campo opcional exista. Una respuesta exitosa solo confirma el enrutamiento.

El flujo de trabajo acepta los seis tipos de eventos de la versión 1 y devuelve un código HTTP 400 para eventos o versiones desconocidos. Deshabilita el guardado del historial de ejecución, pero n8n aún puede almacenar temporalmente los cuerpos de las solicitudes antes de [eliminación de datos de ejecución](https://docs.n8n.io/hosting/scaling/execution-data/). Revise la retención, las copias de seguridad y los permisos de acceso antes de enviar datos de salud.

<a name="message-format"></a>

## Formato del mensaje

Ambos sistemas de transporte utilizan la misma versión de JSON. Los siguientes datos son simulados.

```json
{
  "version": 1, "event_type": "night_saved", "time": "2026-10-19T14:15:00Z",
  "date": "2026-10-18", "partial": false,
  "usage_minutes": 411, "ahi": 1.4, "leak_l_min": 8.5, "score": 93, "mask_count": 3
}
```

`time` es la hora del evento en UTC y `date` es la fecha del informe de origen. El uso es el tiempo de tratamiento y el AHI indica los eventos por hora. Para la fuga total se usa `total_leak_l_min` en lugar de `leak_l_min`. Se omiten los datos ausentes o no seleccionados. Los cambios de sesión y las comprobaciones de conexión no envían datos nocturnos. Los envíos automáticos y los eventos de prueba incluyen un `event_id` único que también se envía en la cabecera HTTP `Idempotency-Key`. Las actualizaciones de conexión incluyen `connected`. Los mensajes en directo pueden incluir `pressure_cm_h2o`, `live_leak_l_min`, `respiratory_rate`, `tidal_volume_ml`, `minute_ventilation_l_min` hasta dos veces por minuto.

Las direcciones y credenciales se almacenan en el llavero de este dispositivo. Se requiere HTTPS o MQTTS, incluso en redes locales. Los destinos no cifrados existentes permanecen editables. La entrega automática, los reintentos y las pruebas se suspenden hasta que se proporcione un punto final seguro. Los webhooks no siguen las redirecciones. OpenSnooze envía directamente al destino seleccionado y excluye detalles de la cuenta, identificadores de hardware, señales sin procesar y datos de HealthKit. El destino puede registrar o almacenar datos. La configuración de uso compartido persiste a través de los cambios en los informes. **Olvidar conexión** detiene futuras transmisiones y elimina las credenciales guardadas.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/SmartHome.md">English</a>&nbsp; <a href="../../bg/Guides/SmartHome.md">Български</a>&nbsp; <a href="../../de/Guides/SmartHome.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/SmartHome.md">Français</a>&nbsp; <a href="../../it/Guides/SmartHome.md">Italiano</a>&nbsp; <a href="../../ja/Guides/SmartHome.md">日本語</a><br>
  <a href="../../ko/Guides/SmartHome.md">한국어</a>&nbsp; <a href="../../pt/Guides/SmartHome.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/SmartHome.md">Русский</a>&nbsp; <a href="../../fi/Guides/SmartHome.md">Suomi</a>&nbsp; <a href="../../uk/Guides/SmartHome.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/SmartHome.md">简体中文</a>
</p>
