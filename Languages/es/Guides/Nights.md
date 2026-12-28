# Tu informe nocturno

[Todas las guías](README.md) · [Lea una noche](#reading-a-night) · [Puntuación](#opensnooze-estimate) · [Registro y equipo](#journal-and-equipment) · [Modo noche](#bedside-mode) · [Notificaciones](#notifications)

<a name="reading-a-night"></a>

## Lectura de una noche

Deslice el dedo sobre la pantalla de resultados o utilice las flechas de fecha para navegar entre las noches registradas. Toque la fecha para acceder al calendario. Los círculos muestran las puntuaciones sobre 100. Si el informe no tiene puntuaciones, los recuadros muestran el tiempo de terapia. Toque la puntuación para ver su desglose. El indicador de la hora muestra la hora local de su dispositivo.

Toque en la puntuación para ver un análisis detallado animado cuando los cuatro componentes estén disponibles. Pequeños gráficos junto a las cuatro mediciones muestran datos de siete fechas, dejando espacios para lecturas faltantes. Las losetas del calendario utilizan un contorno punteado para las noches incompletas, fechas atenuadas sin información para los informes faltantes y un avión para indicar el uso de un dispositivo de viaje. Un avión indica que la fuente fue un AirMini o Transcend Micro, incluso si estaba en casa.

Toque **¿Qué ha cambiado?** en una noche completada para compararla con hasta 30 noches anteriores. Cada medición requiere al menos cinco noches anteriores con ese valor. El rango sombreado en el historial muestra la mitad central de sus propias mediciones. Una línea continua aparece cuando esos valores coinciden. El rango describe su historial y no establece un objetivo de tratamiento.

Deslice hacia **Cronología nocturna** o toque **Siguiente evento** para ver qué ocurrió en ese momento. Las señales guardadas y las etapas del sueño disponibles siguen el mismo marcador de tiempo. Abra **Comparar señales nocturnas** o **Fases del sueño** y arrastre el dedo a través de un gráfico para alinear las lecturas. Para comparar etapas, se necesita acceso a Apple Health. Las señales requieren muestras con marca de tiempo, importadas o provenientes de un dispositivo AirSense con **Lecturas en directo** y **Guardar gráficos nocturnos** habilitados. Los promedios diarios por sí solos no pueden generar una línea de tiempo. Las fechas corresponden al informe original. Las horas se muestran en la zona horaria de tu dispositivo.

**Detalles de la noche** muestra hasta tres datos importantes. Para AirSense 11, estos son la frecuencia respiratoria típica (mediana), la fuga de la mascarilla y la presión de la mascarilla, cuando estén disponibles. La puntuación de ajuste de la mascarilla sigue utilizando el percentil 95 de la fuga. Toque la tarjeta para ver los minutos de terapia por hora, disponibles en tiempo real o a partir de datos importados, y la lista completa de lecturas. Solo las sesiones con horas de inicio y fin conocidas contribuyen al gráfico horario.

Abra **Noche → … → Comparar noches** y toque cualquiera de las fechas para modificarlas. **Personalizar noche** le permite arrastrar las tarjetas para ordenarlas o tocar una para fijarla o ocultarla. La disposición se guarda en este dispositivo. **Hitos** muestra los logros obtenidos por las noches completadas en el historial de la máquina seleccionada, junto con los hitos importados. OpenSnooze guarda las fechas, crea sus propios títulos y descripciones, y utiliza un mensaje general para los hitos que no reconoce. Esto se aplica tanto a los historiales guardados como a las nuevas exportaciones. Una "noche de viaje" se refiere a una noche registrada en un Transcend Micro o un AirMini. Puede consultar los 16 logros de la aplicación para un equipo o para todos sin cambiar la selección de la pantalla «Noche».

En el iPad, una ventana amplia mantiene el calendario junto al informe. Utilice las teclas Comando + Flecha Izquierda y Comando + Flecha Derecha para navegar entre las noches. La sección "Historial" proporciona más espacio para los gráficos, y las secciones "Configuración" y "Equipo" utilizan dos columnas cuando es posible. Las ventanas más pequeñas vuelven a mostrar la información en un solo orden. Para tener el mismo historial en ambos dispositivos, active la sincronización cercana o transfiera una copia de seguridad JSON de OpenSnooze. Cada dispositivo mantiene su propia copia.

**Ajustes → Personalizar noche → Solo los números**

Muestra el uso, los eventos y las fugas. Los logros siguen en Historial. **Restaurar mi diseño**

Toca **Eventos / hora** para ver el recuento por tipo o **Fuga de aire** para ver la gráfica en torno al valor más alto. En **Detalles de la noche** se muestran la media y el intervalo de las muestras de presión disponibles.

**Explorar gráficos → Compartir gráfico** · **Historial → Compartir gráfico**

Solo se compartirá esta imagen. Se excluyen las fechas, los nombres de los equipos y las notas.

<a name="opensnooze-estimate"></a>

## Estimación de OpenSnooze

El **Estimación de OpenSnooze** es nuestra propia puntuación, sobre 100. OpenSnooze la calcula en su dispositivo para los informes Bluetooth de AirSense 11, tanto para los nuevos como para los guardados previamente. Toque la puntuación en la pantalla "Noche" para ver cómo se suman las cuatro mediciones. Las puntuaciones proporcionadas por otras aplicaciones pueden ser diferentes y conservan sus etiquetas de origen originales.

| Medición | puntos |
| --- | --- |
| Tiempo de uso | Menos de 60 minutos dan 0 puntos. En los demás casos, divide los minutos entre 6 y redondea al entero más cercano (0,5 hacia arriba). Máximo de 70 puntos. |
| Percentil 95 de fuga | Por debajo de 17 L/min se obtienen 20 puntos. Se resta 1 al llegar a 17 L/min y otro por cada 2 L/min adicionales, hasta llegar a 0 a los 55 L/min. |
| Eventos / hora | Empiezas con 5 puntos y pierdes 1 al alcanzar cada umbral (7, 10, 13, 16 y 19). |
| Veces que te pones y te quitas la mascarilla | 1–2 → 5 · 3 → 4 · 4 → 3 · 5 → 1 · 6+ → 0 |

Un día sin datos que aún está en progreso se omite si existe información de la noche anterior. Un día con uso nulo se registra como 0. Una noche con uso requiere que se registren las cuatro mediciones. OpenSnooze conserva las puntuaciones proporcionadas y deja los informes incompatibles, incluyendo el total de fugas y las sesiones combinadas, sin puntuar. La estimación se basa en sus configuraciones existentes para el widget, la función "Watch", las notificaciones y el uso compartido con el hogar inteligente. La carga de noches anteriores no las vuelve a enviar.

En la pantalla de "Noche" y en la sección de "Historial", el anillo se llena proporcionalmente a la puntuación. La luna cambia de una luna creciente violeta a azul en el 80, a verde menta en el 90 y a melocotón en el 97. OpenSnooze muestra una luna dorada completa para una puntuación de 100. La animación respeta la opción "Reducir movimiento". Las noches incompletas utilizan una redacción provisional. Un índice de apnea-hipopnea (IAH) superior a 5 o una fuga de la mascarilla en el percentil 95 de al menos 24 L/min indican que es necesario revisar detenidamente la información relevante. La regla de la fuga excluye la fuga total. La puntuación describe la terapia registrada y no puede medir la calidad del sueño.

<a name="journal-and-equipment"></a>

## Registro y equipo

- **Noche → … → Diario del sueño** Guarda las etiquetas y una nota para la fecha seleccionada, permitiendo acceder a esta información en diferentes dispositivos. En **Historial → Diarios y comparaciones**, seleccione una etiqueta para comparar las noches de terapia completadas con otras entradas del diario. Las fechas sin registro se excluyen.
- **Equipo → Registro de equipos y piezas de repuesto** Registra el primer uso y los reemplazos de la máquina. Introduzca la fecha que aparece en el primer informe de esa pieza. El contador de uso registra todos los minutos utilizados en esa máquina desde el último reemplazo, incluyendo las noches incompletas. Expanda la información de la pieza y toque una fecha para comparar hasta 14 noches de terapia completas antes y después de ella. La fecha de cambio se considera como "después". También puede comparar cualquier fecha del historial.
- Para ampliar una sección, toque **Ahorros y objetivo de uso** para contar las piezas adicionales que tenga disponibles. Elija **Notificar cuando sea bajo** para configurar un recordatorio en el nivel que desee. Al registrar un repuesto, deje **Tome uno de mis repuestos** activado si utilizó uno. Ingresar la misma fecha dos veces utiliza solo un repuesto.
- El registro de uso y el registro de equipos se almacenan en este dispositivo en un archivo protegido, excluido de las copias de seguridad, las exportaciones de informes, los comentarios y la sincronización con otros dispositivos. Eliminar todos los informes borra ambos registros. Eliminar una máquina elimina sus componentes, pero conserva las entradas del registro compartido.

- **Diario del sueño → Nombre de la mascarilla** · **Equipo → Comparar mascarillas** Indica la mascarilla en cada entrada del diario. Solo cuentan las noches completas sin conflictos de este historial. Las diferencias no demuestran causalidad.
- **Historial → Diarios y comparaciones → Descanso y terapia** Compara los promedios según tu valoración matinal de los últimos 90 días del informe. Solo se incluyen noches completas valoradas. Las diferencias no demuestran causalidad. **Incluir sueño de Salud de Apple**

<a name="bedside-mode"></a>

## Modo noche

<img src="Images/bedside.png" width="384" alt="Un reloj con poca iluminación que muestra las 10:30, y la opción &quot;Mantener pantalla encendida&quot; está activada.">

1. [Conecte su dispositivo AirSense 11](Machines.md#airsense-11-pairing) y encienda **Mantener conexión**.
2. Abra **Noche → … → Modo noche** o **Ajustes → Conexión y actividad → Modo noche**. Toque el nombre que aparece en la pantalla y seleccione **Un reloj silencioso** para un fondo negro.
3. Toque el icono del sol para ajustar el brillo. Active **Mantener la pantalla encendida** y mantenga el modo "Cama" activado. OpenSnooze recuerda la configuración de este dispositivo y mantiene la pantalla encendida mientras la terapia está activa.

**En iPhone Duo** Coloque el teléfono dentro de una funda con la pantalla exterior orientada hacia usted. Permita la rotación en horizontal. El reloj, el tiempo de la sesión y el estado de la conexión se muestran en negro. Este diseño actualiza el reloj una vez por minuto. Toque la pantalla para mostrar los controles. Para usar su diseño habitual, toque el nombre de la pantalla y desactive **Modo de tienda en el paisaje**. Esta opción también se aplica al modo horizontal compacto en otros iPhones.

Abra **Ajustes → Personalizar la pantalla** o toque **Personalizar** en el modo "Cama". Comience con "Moonrise", "Reloj silencioso", "Lecturas en tiempo real" u "Orbit". Las flechas cambian los diseños. Toque el nombre del diseño para agregar, duplicar, renombrar, restaurar o eliminar un diseño. Debajo de **Diseño**, arrastre los elementos para reorganizarlos o toque uno para moverlo hacia arriba o hacia abajo y cambiar su tamaño, alineación o color. Toque la vista previa para ver datos de muestra en tamaño completo. **Guardar** guarda sus diseños y selección en este dispositivo. **Lecturas** cambia lo que se muestra. Los datos en tiempo real aún requieren habilitar **Ajustes → Conexión y actividad → Lecturas en directo**.

Durante la terapia, los controles de la interfaz se desvanecen después de ocho segundos. Toque la pantalla para que vuelvan a aparecer. VoiceOver y Switch Control mantienen los controles visibles. La interfaz utiliza la hora local para simular el amanecer y el atardecer, y muestra un brillo suave por la mañana. El fondo permanece negro. Ambas opciones son ajustables por pantalla, como se indica en **Personalizar la pantalla**.

Durante una interrupción de la conexión Bluetooth, el modo "Cama" muestra que está verificando la terapia durante un máximo de dos minutos. Si la misma máquina confirma que la terapia continúa durante ese período, el reloj mantiene la hora de inicio original. Un intervalo más largo reinicia el temporizador cuando se detecta nuevamente la terapia. Salir del modo "Cama" o finalizar la terapia libera la pantalla. La función de "Bloqueo de pantalla" y el modo "En espera" utilizan la configuración de "Actividad en vivo" separada.

## Informes y alertas

**Noche** muestra la duración del tratamiento, las puntuaciones disponibles y los puntos de cada componente, el número de eventos, los intervalos de tiempo, las mediciones y una lista de eventos. Las estimaciones locales, las puntuaciones de CpapDash y las puntuaciones importadas de myAir tienen etiquetas separadas. Las mediciones faltantes permanecen en blanco. Seleccione una señal y, a continuación, toque el gráfico para examinar su muestra más cercana. Los gráficos utilizan los datos proporcionados por la fuente seleccionada. Por ejemplo, un archivo de resumen no puede proporcionar una forma de onda de respiración. Toque la puntuación para ver el desglose de puntos, una métrica para obtener una explicación, la última lectura y un gráfico de 14 días. Los cambios se comparan con la noche anterior, teniendo en cuenta el uso registrado, omitiendo los días en blanco y las mediciones incompatibles. La luna y las estrellas se mueven mientras la aplicación está activa, a menos que esté habilitada la opción "Reducir movimiento".

**Fases del sueño** muestra una vista previa cuando Apple Health proporciona datos de sueño. Toque para conectar, cambiar la fuente o comparar con las sesiones de terapia registradas. Esta vista de solo lectura comienza al mediodía local en la zona horaria de informe, selecciona una fuente a la vez y cuenta los períodos de sueño superpuestos solo una vez. Excluye las entradas realizadas en la cama y mantiene las muestras de Health fuera de las exportaciones.

**Historial** Incluye un calendario, una lista, comparaciones de 7, 30, 90 y 365 días, y un archivo PDF para el período seleccionado. Los promedios incluyen solo las noches en las que se registró esa medición. Las tendencias de la señal promedian las muestras de cada noche antes de calcular el promedio entre las noches. No se utilizan interpolaciones para rellenar las noches faltantes. Las rachas y los logros se muestran cuando están disponibles.

Las líneas discontinuas proporcionan contexto. El [Guía de referencia para estudios del sueño en adultos](https://pmc.ncbi.nlm.nih.gov/articles/PMC10359192/) indica 5 eventos por hora. El [Referencias sobre fugas no deseadas en los dispositivos ResMed](https://pmc.ncbi.nlm.nih.gov/articles/PMC5447296/) se aplica al percentil 95 nocturno para máscaras nasales y de cobertura total. El flujo total de fuga incluye el flujo de la válvula y utiliza el promedio propio del usuario. Las líneas de uso y de encendido/apagado de la máscara explican las reglas de puntuación estimadas, cuando corresponda. Estas comparaciones no establecen objetivos de tratamiento individuales.

<a name="notifications"></a>

### Notificaciones

Abra **Ajustes → Notificaciones** o **Ayuda y comentarios → Notificaciones** en la pantalla de bienvenida. Cada alerta es opcional. Elija una, edite el título, el mensaje y el sonido, y luego toque **Activar**. **Enviar esta vista previa como prueba** envía una prueba única sin activar la programación. Cualquier persona que pueda ver las vistas previas de la pantalla de bloqueo podría ver el mensaje y los números. Las nuevas alertas mantienen los resultados privados. Active **Mostrar mis datos** para elegir qué datos mostrar, o desactive para omitir las fechas y los números. Las selecciones existentes se conservan. Revise también su texto personalizado.

- **Agregar resumen** y **Añadir resumen** le permiten configurar hasta cuatro horarios adicionales, cada uno con días, horarios, mensajes, lecturas y sonidos separados. Abra un horario adicional para editarlo o eliminarlo.
- **Informe faltante** Verifica la fecha de informe del día anterior en la vista seleccionada. Elija una hora posterior a su hora habitual de despertar. Toque el recordatorio para ver el estado de la conexión, luego **Conectar o recuperar sesiones** para consultar el historial de AirSense. Los recordatorios se programan con una semana de antelación y se actualizan cada vez que abre la aplicación y guarda los informes.
- **Resumen del sueño** puede llegar a su dispositivo todos los días o en días seleccionados. Por ejemplo, puede elegir martes y viernes a las 8:00 AM. El resumen siguiente utiliza la información de la noche más reciente, con fecha del día programado o posterior. Si no hay un informe disponible, esa entrega se omitirá.
- **Después de guardar un informe** Inicia un temporizador para una importación confirmada o un guardado automático de AirSense. Elija las horas y los minutos, o cero para una entrega inmediata. Un guardado más reciente reemplaza el resumen pendiente. Los días de la semana seleccionados se aplican a la entrega, incluyendo los retrasos que cruzan la medianoche.
- **Después de que finalice una sesión de terapia** Utiliza una señal de interrupción detectada por AirSense 11 o HMS-CPAP. Un reinicio cancela la espera. Con **Mantener conexión** activado y las lecturas seleccionadas, OpenSnooze solicita a AirSense un informe correspondiente. Si el guardado automático está desactivado, la lectura solo completa la notificación. No guarda ni envía un informe. Para HMS-CPAP, guarde un informe nuevo durante la espera. Si se retrasa, el mensaje puede incluir el tiempo de sesión que OpenSnooze observó cuando **Duración** está seleccionado. Un informe correspondiente puede actualizar ese mensaje silenciosamente durante dos horas si aún está en el Centro de Notificaciones. Cerrar la conexión antes de una interrupción evita la detección.
- **Resumen de 7 días** Calcula el promedio de las lecturas disponibles para cada medición, considerando los siete días anteriores al día seleccionado. Los días faltantes se omiten. Para generar un resumen, se requiere al menos una noche registrada. La duración se refiere al tiempo de uso del dispositivo. Los valores de AHI (Índice de Apnea-Hipopnea), fugas, puntuación y el número de veces que se enciende/apaga la mascarilla solo se muestran cuando están disponibles y se han seleccionado. Las noches incompletas se indican.
- En **La hora de acostarse**, active **Omitir si la terapia ha comenzado** para omitir el próximo recordatorio cuando OpenSnooze detecta el uso de AirSense 11 o la terapia HMS-CPAP dentro de las seis horas anteriores. La función de monitoreo debe estar activa. OpenSnooze programa el mismo día de la semana para la semana siguiente y restaura su programación recurrente en una sesión posterior o al visitar la aplicación.
- **La hora de acostarse** y **Cuidado del equipo** se repiten los días de semana seleccionados hasta que se desactiven. **Fechas de reemplazo** utiliza los mismos recordatorios de 9:00 AM que el dispositivo. También puede personalizar las alertas para un informe guardado y para el inicio y el final de una sesión.

OpenSnooze programa las notificaciones localmente. Los resúmenes programados utilizan informes guardados. No sincronizan automáticamente un dispositivo ni obtienen nuevos datos en el momento de la entrega. Cambiar el informe seleccionado actualiza los resúmenes del calendario. Eliminar un dispositivo borra los recordatorios de equipo. Eliminar todo el historial también desactiva los resúmenes y los recordatorios programados.

El monitoreo de AirSense se suscribe a los cambios de estado y verifica cada minuto mientras está en primer plano. La escucha en segundo plano es opcional y depende de las actualizaciones de Bluetooth. Una pérdida de conexión nunca se considera una interrupción. Si la terapia finalizó durante una interrupción, una reconexión puede recuperar la noche correspondiente sin reproducir una automatización en tiempo real. Las pruebas de ajuste de la mascarilla y las pruebas de funcionamiento están excluidas. **HMS-CPAP → Ver esta sesión** verifica el punto final en tiempo real cada 15 segundos mientras esa pantalla está abierta y activa. La primera observación y las reconexiones establecen una línea de base. HMS verifica las pausas cuando el teléfono está bloqueado.

[Todas las guías](README.md)

---

<p align="center">
  <a href="../../../Guides/Nights.md">English</a>&nbsp; <a href="../../bg/Guides/Nights.md">Български</a>&nbsp; <a href="../../de/Guides/Nights.md">Deutsch</a>&nbsp; <strong>Español</strong>&nbsp; <a href="../../fr/Guides/Nights.md">Français</a>&nbsp; <a href="../../it/Guides/Nights.md">Italiano</a>&nbsp; <a href="../../ja/Guides/Nights.md">日本語</a><br>
  <a href="../../ko/Guides/Nights.md">한국어</a>&nbsp; <a href="../../pt/Guides/Nights.md">Português&nbsp;(Brasil)</a>&nbsp; <a href="../../ru/Guides/Nights.md">Русский</a>&nbsp; <a href="../../fi/Guides/Nights.md">Suomi</a>&nbsp; <a href="../../uk/Guides/Nights.md">Українська</a>&nbsp; <a href="../../zh-Hans/Guides/Nights.md">简体中文</a>
</p>
