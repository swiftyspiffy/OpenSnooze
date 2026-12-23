# Conectar otras herramientas

[Todas las guías](README.md) · [Node-RED](#bedtime-lamp) · [n8n](#nightly-log) · [MQTT](#mqtt-dashboard)

Cada destino tiene sus propios interruptores en **Ajustes → Casa inteligente**. Comience con la opción de compartir desactivada. Elija solo las mediciones que desea compartir. Mantenga las direcciones privadas y utilice un receptor en el que confíe. Una función **Prueba de conexión** prueba la ruta sin enviar su informe. Otros eventos de prueba utilizan mediciones simuladas y aún pueden ejecutar acciones reales.

<a name="bedtime-lamp"></a>

## Lámpara de noche

Utilice esto si ya controla una lámpara con regulador de intensidad desde Node-RED. Necesitará una fuente de datos en tiempo real, como una [AirSense 11 con Keep connected](Machines.md#airsense-11-pairing). No se requieren mediciones nocturnas.

<img src="Images/lamp.png" width="384" alt="Cuando se inicia una sesión, omita los eventos de prueba y atenúe la luz al 15 por ciento para los eventos reales.">

1. Importe el [Flujo de Node-RED](../../../Examples/Node-RED.json). En **Choose a private path**, reemplace el marcador de posición con un valor aleatorio extenso. Restrinja el acceso a su red e implemente.
2. En OpenSnooze, seleccione **Ajustes → Casa inteligente → Otras conexiones**. Pegue la dirección HTTPS completa de esa ruta, nómbrala "Lámpara de noche" y toque **Guardar conexión**.
3. Abra **Lámpara de noche → Eventos de prueba → Prueba de conexión → Envía el evento de prueba**. Busque `test` en la barra lateral de depuración de Node-RED.
4. En el flujo, conecte la salida **segundo** de **Night / Start / End / Test / Connection / Live** a un nodo de depuración temporal que muestre únicamente `msg.payload.event_type`. Despliegue y envíe **Eventos de prueba → Sesión iniciada**. Espere `session_started`.
5. Reemplace ese nodo temporal con un [Cambiar nodo](https://nodered.org/docs/user-guide/nodes#switch) que permita el paso de mensajes solo cuando `msg.payload.simulated` **is null**. Los eventos reales omiten este campo. Los eventos de prueba lo establecen en `true`. Después del cambio, reemplace la carga útil entrante con el comando que espera su lámpara existente, como un brillo fijo del 15%. Un nivel fijo es seguro de repetir si un mensaje llega dos veces.
6. Implemente y repita el inicio simulado. La lámpara debe permanecer sin cambios. En OpenSnooze, active **Sesión iniciada** en la sección **Eventos en vivo** para este destino. Verifique la lámpara durante su próxima sesión real.

Si también utiliza su dispositivo para siestas, agregue una condición de horario nocturno en la configuración del flujo de su lámpara.

<a name="nightly-log"></a>

## Registro nocturno

Utilice n8n para mantener una fila por fecha de informe. Este ejemplo asume un único dispositivo. Los informes de diferentes dispositivos con la misma fecha pueden sobrescribirse entre sí. Elija un grupo privado [proyecto n8n](https://docs.n8n.io/data/data-tables/) cuyos miembros puedan ver sus datos.

<img src="Images/nightlyLog.png" width="384" alt="Una única entrada del 21 de diciembre muestra 6 horas y 30 minutos, que se registra como 6.5 horas en n8n.">

1. [Configure el flujo de trabajo n8n incluido](SmartHome.md#n8n) y verifique la conexión. En ese proyecto, cree una tabla de datos con una columna de texto llamada `night` y una columna numérica llamada `hours`.
2. Conecte el [Filter](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.filter/) al [producción regular](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.respondtowebhook/) de **Night saved**. Utilice una condición booleana y asegúrese de que la siguiente expresión sea verdadera. Esto excluye las pruebas y los datos faltantes, manteniendo un valor cero reportado.

   ```js
   {{ $json.body.simulated !== true && !!$json.body.date && typeof $json.body.usage_minutes === 'number' }}
   ```

3. Conecte el filtro a un [Nodo de tabla de datos](https://docs.n8n.io/integrations/builtin/core-nodes/n8n-nodes-base.datatable/rows/). Elija **Row → Upsert** y la tabla que creó. Asocie `night` con `{{ $json.body.date }}`. Asigne `night` a ese mismo valor y `hours` a `{{ $json.body.usage_minutes / 60 }}`. Publique el flujo de trabajo.
4. En el destino OpenSnooze guardado, envíe **Eventos de prueba → Noche completa**. La tabla debe permanecer vacía. Luego, en **Resultados nocturnos**, seleccione solo **Tiempo de uso**. Toque **Revisar y enviar la última noche**, verifique la fecha y el destino, y envíe un informe real cuando esté listo.
5. Consulte la tabla para verificar la fecha y la hora. Enviar el mismo informe nuevamente debería actualizar la misma fila. Si desea que esto suceda automáticamente, active **Enviar después de cada guardado**.

Una noche parcial puede cambiar en el siguiente guardado. Para registrar solo informes completos, agregue `&& $json.body.partial === false` a la expresión del filtro. Verifique la tabla directamente, ya que el flujo de trabajo responde antes de escribir la fila.

<a name="mqtt-dashboard"></a>

## Panel de control MQTT

Utilice esto si su panel de control puede leer datos JSON desde un broker MQTT.

<img src="Images/mqtt.png" width="384" alt="Seleccione el tiempo de uso, revise y envíe los datos de la última noche, y luego verifique la misma duración en el panel de control.">

1. En **Ajustes → Casa inteligente → MQTT**, introduzca la dirección de su corredor y una cuenta específica, y luego toque **Guardar conexión**. Utilice el puerto TLS del corredor con `mqtts://`.
2. Abra la ubicación guardada y expanda **MQTT Detalles**. Copie el tema que termina en `/#`. Conceda a la aplicación permiso para publicar en ese canal y a su panel de control permiso para leerlo.
3. Comience ejecutando el componente "dashboard" primero. Envíe **Eventos de prueba → Prueba de conexión** y busque `test` en el tema que termina con `/test`. El "broker" no almacena estos mensajes para suscriptores posteriores.
4. Para su panel de control, reemplace el `/#` final con `/night`. Muestre las banderas `date`, `usage_minutes` y `partial` del informe. Ignore los mensajes donde `simulated` es verdadero. Muestre un guion si una lectura falta.
5. En OpenSnooze, seleccione **Tiempo de uso**, borre cualquier campo innecesario y toque **Revisar y enviar la última noche**. Verifique la fecha y el valor en el panel de control antes de activar **Enviar después de cada guardado**.

Para una rutina personalizada, suscríbase a `/session` en su lugar y active las dos opciones de cambio de sesión. Consulte [campos de mensaje](SmartHome.md#message-format) y [Descubrimiento MQTT](SmartHome.md#mqtt-and-home-assistant-discovery) para obtener más opciones.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/Workflows.md">English</a>&nbsp; <a href="../../bg/Guides/Workflows.md">Български</a>&nbsp; <a href="../../de/Guides/Workflows.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Workflows.md">Français</a>&nbsp; <a href="../../it/Guides/Workflows.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Workflows.md">日本語</a><br>
  <a href="../../ko/Guides/Workflows.md">한국어</a>&nbsp; <a href="../../pt/Guides/Workflows.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Workflows.md">Русский</a>&nbsp; <a href="../../fi/Guides/Workflows.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Workflows.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Workflows.md">简体中文</a>
</p>
