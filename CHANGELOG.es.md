# Changelog

Todos los cambios notables de VeganLens (iOS) se documentan en este archivo.

El formato se basa en [Keep a Changelog](https://keepachangelog.com/es-ES/1.0.0/).

Este es el changelog secundario en español. `CHANGELOG.md` es el changelog
principal en inglés. Actualiza ambos ficheros a la vez al añadir o publicar una
versión para que App Store Connect pueda ofrecer notas en los dos idiomas.

## [Sin publicar]

### Cambiado
- El correo de contacto de la política de privacidad, las páginas de soporte y las fichas de las tiendas es ahora ramivisuals1@gmail.com.

## [2.0.13 (98)] - 2026-12-29

### Cambiado
- Los avisos de "¿Veredicto incorrecto?" van ahora a ramivisuals1@gmail.com.

- Ajustes empieza ahora con "Alérgenos y avisos": tus alérgenos con un resumen de los que vigilas, la opción de avisar también por trazas y las listas de ingredientes y aditivos a vigilar, que se pueden plegar. Accesibilidad y apariencia pasa al final, justo antes de datos y almacenamiento.

### Corregido
- Veredicto vegano: los aromas con nombre de carne o pescado (por ejemplo "condimento preparado sabor a ternera", "aroma de pollo" o "beef flavouring") salen ahora como dudosos y no como no aptos, porque suelen ser sintéticos o vegetales. La carne con un sabor ("carne de pollo con sabor a barbacoa") sigue saliendo como no apta.

## [2.0.12 (97)] - 2026-12-29

### Añadido
- Ajustes permite elegir el tema del sistema, claro u oscuro, previsualizar los cambios de accesibilidad y alternar entre una ficha de producto simple y otra detallada. También puedes activar el escaneo continuo y desactivar la búsqueda de alternativas.
- Los recordatorios de B12 y vitamina D muestran la próxima notificación programada, permiten probar los avisos y ofrecen acceso a los permisos de iOS si están desactivados.
- Consulta la fecha de la última exportación, el número de productos en caché y el tamaño de sus datos. «Acerca de VeganLens» explica el análisis y sus fuentes.
- Si un producto no aparece o faltan ingredientes, puedes analizar una foto de la etiqueta directamente desde el resultado. Al finalizar el escaneo continuo, un resumen permite revisar los productos dudosos, sin datos y no aptos.
- La ficha avisa de cambios en el veredicto o en los datos de composición entre consultas completas y permite comparar el antes y el después. Una actualización de datos no confirma una reformulación.
- Pulsa un ingrediente destacado para consultar su origen y el glosario. Puedes añadir ingredientes y aditivos a la lista de vigilancia desde sus fichas.

### Cambiado
- Ajustes agrupa las opciones en Personalización, Bienestar, Herramientas, Datos y almacenamiento e Información. El perfil muestra recuentos de alérgenos y elementos vigilados. Los horarios solo aparecen si el recordatorio está activo.
- Los productos aptos ya no repiten la lista de ingredientes como evidencia. Los demás resultados muestran primero hasta tres motivos y permiten ver el resto. Las fichas priorizan las alertas personales y permiten desplegar ingredientes, aditivos, alérgenos y nutrición.
- Se unificaron los títulos, iconos y colores de los veredictos y se mejoró la navegación con VoiceOver. Las estadísticas también se abren desde el historial y el glosario desde los aditivos.

### Corregido
- El escáner respeta las preferencias de vibración y sonido al detectar códigos automáticamente.
- Si aún no has elegido una hora para la B12, el recordatorio usa las 09:00 que muestra Ajustes en lugar de medianoche.
- Los productos que Open Food Facts clasifica como veganos y cuyos ingredientes animales solo son trazas lo explican. Las trazas identificadas se distinguen de los ingredientes añadidos.

## [2.0.11 (96)] - 2026-12-28

### Corregido
- Ajustes: el recordatorio de vitamina D mostraba "b12_reminder_frequency" en lugar de "Cada cuánto", y las opciones de vibración y sonido del escáner salían con su nombre interno. El selector de día de la vitamina D se llama ahora "Día de la semana".

## [2.0.10 (95)] - 2026-12-28

### Añadido
- Recordatorio de vitamina D en Ajustes: cada semana, cada 2 semanas o cada mes, con la hora y el día de la semana o del mes que elijas. En los meses más cortos avisa el último día. La notificación tiene un botón "Ya la he tomado ✅" que salta el aviso hasta el siguiente periodo.

## [2.0.9 (94)] - 2026-12-17

### Cambiado
- "¿Veredicto incorrecto?" es ahora un botón pequeño con una exclamación dentro del veredicto, y abre la app de correo con el aviso dirigido a r.alvarezmar@gmail.com; si no hay app de correo, se abre el menú de compartir como antes.
- Análisis de ingredientes: los títulos de producto, los encabezados "Ingredientes" y la información nutricional que Open Food Facts incluye como ingredientes ya no salen como ingredientes sin confirmar (por ejemplo "Ingredientes", "Por" o "valor energético").

## [2.0.8 (93)] - 2026-12-16

### Añadido
- Botón "¿Veredicto incorrecto?" en la ficha del producto: comparte un aviso ya rellenado con el código de barras, el veredicto, su motivo y los ingredientes, para corregir los fallos con casos reales.

### Cambiado
- Análisis de ingredientes: los títulos de producto, los encabezados "Ingredientes:", la información nutricional y los porcentajes del texto de ingredientes ya no dejan un producto como "origen incierto", y se reconocen más ingredientes vegetales (naranja, canela, palma, nueces, almendras, vainillina…). Cuando aún no se puede confirmar el origen de un ingrediente, el motivo lo nombra. Los productos que solo tienen texto de ingredientes, sin clasificación de Open Food Facts, salen como veganos (orientativo) si todos sus ingredientes son vegetales o neutros.

## [2.0.7 (92)] - 2026-12-11

### Añadido
- Recordatorio de B12: botón "Ya la he tomado ✅" en la notificación y "La he tomado hoy" en Estadísticas, que además muestra tu racha actual y la mejor. Si ya la has marcado, ese día no salta el aviso.

## [2.0.6 (91)] - 2026-12-09

### Añadido
- Analizar ingredientes con una foto: ahora también puedes elegir una foto de la galería, además de hacerla.

### Cambiado
- La app se compila ahora con Xcode 27 y el SDK de iOS 27, como exige la App Store.
- Recordatorio de B12: 12 mensajes nuevos, por ejemplo "La B12 no se toma sola." o "Hola, soy tu sistema nervioso. ¿Nos tomamos ya la B12 o qué?". Ahora rotan 20.

## [2.0.5 (90)] - 2026-12-01

### Cambiado
- Recordatorio de B12: cada aviso muestra ahora un mensaje más divertido elegido al azar (por ejemplo, "¡Tu B12 te echa de menos! 💊") en lugar de "Es la hora de tu recordatorio", sin repetir el del aviso anterior.

## [2.0.4 (89)] - 2026-11-30

### Corregido
- Motivo del veredicto: los ingredientes dudosos como el azúcar, los aromas, la vitamina D, el vino o el glicerol salen ahora en el idioma de la app y no en el de la etiqueta del producto (por ejemplo, "Sucre" en una etiqueta francesa).

## [2.0.3 (88)] - 2026-11-30

### Cambiado
- Ficha del producto: la foto del producto sale ahora en grande arriba de la ficha, junto al nombre, en lugar de más abajo, después de los botones.

## [2.0.2 (87)] - 2026-11-27

### Corregido
- Escáner: el recuadro de la cámara y la tarjeta de debajo vuelven a colocarse entre la barra superior y la navegación inferior, así que la tarjeta ya no queda medio tapada por las pestañas y el recuadro sale centrado en la zona visible.

## [2.0.1 (86)] - 2026-11-26

### Añadido
- Recordatorio de B12: ahora eliges los días de la semana del aviso, por ejemplo lunes y jueves, en lugar de cada 1, 2, 3 o 7 días. Por defecto están marcados todos; si tenías un aviso semanal, conserva su día.

## [2.0.0 (85)] - 2026-11-26

### Añadido
- Barra de navegación inferior con Escanear, Biblioteca (historial y favoritos), Compra y Ajustes, como en Android. Cada pestaña conserva sus pantallas al cambiar de una a otra.
- Lista de la compra: muestra cuántos productos están guardados para usarlos sin conexión y tiene un botón para preparar el resto antes de ir a la tienda.
- Comparar: alérgenos, trazas, ingredientes señalados y nutrición por 100 g, con un interruptor "Solo diferencias". Los medicamentos aparecen como no comparables.
- Favoritos: nueva pantalla "Qué ha cambiado", con el veredicto antes y después de cada comprobación automática y el motivo de cada uno.

### Cambiado
- Las contribuciones son un borrador en el dispositivo. No se publica nada, ni siquiera las fotos, hasta que marcas la casilla de consentimiento y pulsas "Publicar la contribución". Al reintentar, no se vuelve a enviar lo que ya se envió.
- Un producto solo cuenta como que tiene datos para el veredicto si tiene sello vegano, una etiqueta decisiva de Open Food Facts o ingredientes con estado conocido. Si una búsqueda queda incompleta, se muestra la copia guardada que sí tiene esos datos.
- Las comprobaciones automáticas de favoritos y escaneos recientes reintentan cada 15 minutos lo que quedó sin terminar, en lugar de esperar un día.
- Resultado del producto: la tarjeta de alérgenos separa los alérgenos declarados de las trazas ("puede contener") y recuerda que el veredicto vegano no descarta los alérgenos. La cabecera indica si los datos se han consultado en línea o son una copia guardada, y su antigüedad.
- Medicamentos: la búsqueda avisa cuando no ha podido consultar CIMA u openFDA, el veredicto solo usa los excipientes declarados (lo que aparece en la descripción se muestra como mención para revisar en el prospecto) y el resultado recuerda leer el prospecto y consultar al médico o farmacéutico.

### Corregido
- Escáner: la tarjeta de debajo de la cámara cabe encima de la nueva barra de navegación inferior, así que ya no se desplaza en móviles como el iPhone 16.
- Los productos de la lista de la compra y de favoritos ya no se borran de la caché sin conexión.
- Un aviso "puede contener" entre paréntesis ya no convierte en trazas los ingredientes que van después, se reconocen los aditivos escritos como "E 120" o "E-120", y la categoría "sustituto de carne" ya no se toma como prueba de que un producto es vegano.

## [1.27.2 (84)] - 2026-11-25

### Cambiado
- El mensaje que se envía al compartir un medicamento es una sola línea, como en los productos, por ejemplo "Ibuprofeno Cinfa 600 mg: Apto ✅". La tarjeta no cambia.

### Corregido
- Búsqueda por nombre: el buscador parecía desactivado porque tenía el mismo color que la tarjeta que lo rodea, y solo respondía si se tocaba justo sobre el texto. Ahora se ve como un campo de texto, con un borde que se ilumina al escribir, y tocar en cualquier parte del recuadro abre el teclado. Al elegir "Alimentos" o "Medicamentos" el cursor también se pone en él.

## [1.27.1 (83)] - 2026-11-24

### Cambiado
- Los resultados compartidos tienen mucho menos texto. La tarjeta muestra la foto, el nombre, la marca y el veredicto, y además los ✓ de "sin lácteos, sin huevo…" si es apto o los ingredientes que causan el veredicto si no lo es. El mensaje que acompaña a la tarjeta es una sola línea, por ejemplo "Galletas de avena: Apto ✅".

## [1.27.0 (82)] - 2026-11-24

### Añadido
- El escáner ahora lee el DataMatrix (el código cuadrado pequeño) de los medicamentos con receta y financiados en España, que ya no llevan código de barras normal, y abre la ficha del medicamento a partir de su código nacional.

### Corregido
- La búsqueda de alimentos por nombre vuelve a funcionar: ahora usa el buscador nuevo de Open Food Facts, porque el antiguo fallaba con "servicio no disponible" en más de la mitad de las búsquedas. El antiguo se sigue usando como respaldo.

## [1.26.0 (81)] - 2026-11-20

### Añadido
- La búsqueda por nombre tiene un selector Alimentos / Medicamentos. Los medicamentos se buscan en CIMA (España) y openFDA (EE. UU.) y abren la tarjeta azul de medicamento.
- Si una búsqueda de alimentos no encuentra nada, el botón "Buscar en medicamentos" repite la búsqueda entre medicamentos.

## [1.25.16 (80)] - 2026-11-19

### Corregido
- Tarjeta de medicamento: la cruz decorativa del fondo ya no queda pegada a la etiqueta "Medicamento".

## [1.25.15 (79)] - 2026-11-19

### Cambiado
- Qué probar: escanea la caja de un medicamento (los españoles empiezan por 847000; los de EE. UU. son UPC que empiezan por 3).
- Revisa la tarjeta azul: excipientes, avisos de origen animal, gluten y lactosa, alertas de tu perfil, prospecto y compartir.
- El personaje píldora solo debe salir en medicamentos, nunca en alimentos.
- Si no encuentra el código, prueba "Buscar como producto".
- Compilada con el Xcode y el SDK de iOS más recientes disponibles en las máquinas de compilación.

## [1.25.14 (78)] - 2026-11-19

### Añadido
- Escaneo de medicamentos: escanea el código de barras de un medicamento para revisar sus excipientes. Los medicamentos españoles se consultan en CIMA (AEMPS) y los de EE. UU. en openFDA.
- El resultado marca excipientes de origen animal (gelatina, lactosa, goma laca…), de origen dudoso (estearato de magnesio, glicerol…), gluten, lactosa y los alérgenos de tu perfil, con un aviso para consultar a tu médico o farmacéutico.
- Los medicamentos tienen su propio resultado y tarjeta para compartir en azul, con un nuevo personaje píldora que solo aparece al escanear medicamentos.

### Cambiado
- El apodo en español del garbanzo ahora es "Garbancid Campeador".

## [1.25.13 (77)] - 2026-11-17

### Añadido
- 15 personajes nuevos en la rotación: garbanzo, lenteja, edamame, tempeh, almendra, cacahuete, nuez, avena, un brik de bebida de avena, tomate, ajo, coliflor, remolacha, aceituna e higo.

### Cambiado
- Los apodos de personajes acabados en "-chu" tienen nombres nuevos (por ejemplo, Manzachu ahora es Manzaflor y Fresachu, Fresalix).

## [1.25.12 (76)] - 2026-11-17

### Añadido
- Nuevo personaje: el melón verde, con brazos y piernas, ya sale en la rotación de personajes.
- Los favoritos se revisan en la comprobación diaria que se hace al abrir la app (hasta 10 al día, por turnos) y una notificación te avisa cuando cambia el veredicto vegano de alguno, por ejemplo tras un cambio de receta.

### Cambiado
- El calabacín está repintado con un sombreado suave y uniforme y un reflejo brillante: sin manchas a parches, con más volumen, el tallo más fresco y los brazos y las piernas del mismo color que el cuerpo.

## [1.25.9 (75)] - 2026-11-16

### Cambiado
- El calabacín tiene una cara más simpática: ojos nuevos con brillo, una sonrisa más amable y mejillas sonrosadas, sin la mancha oscura bajo el ojo y con un verde más fresco.

## [1.25.8 (74)] - 2026-11-12

### Añadido
- La tarjeta de compartir rellena el espacio libre con un aviso de alérgenos, el pie "Analizado con VeganLens" y, en productos aptos, una frase con el motivo, la foto del producto más grande y el checklist "Sin lácteos · Sin huevo · Sin carne ni pescado · Sin miel".

### Cambiado
- Personaje del calabacín mejorado: contorno limpio sin el borde blanco, manchas eliminadas, el doble de resolución y chapa VEGAN nítida.

## [1.25.6 (72)] - 2026-11-12

### Añadido
- La tarjeta de compartir muestra chips de cantidad, Nutri-Score, Green Score y NOVA, y avisos de sello vegano, trazas y aceite de palma cuando hay datos.

### Cambiado
- Chapas VEGAN de los personajes redibujadas, nítidas y bien proporcionadas.

## [1.25.5 (71)] - 2026-11-12

### Cambiado
- Diseño de la tarjeta para compartir: icono, titular y personaje más pequeños; ficha del producto más grande con la foto junto al nombre.

## [1.25.4 (70)] - 2026-11-12

### Cambiado
- La tarjeta para compartir incluye una miniatura de la foto del producto cuando está disponible.

## [1.25.3 (69)] - 2026-11-11

### Cambiado
- El motivo del veredicto muestra los ingredientes animales en el idioma de la app (por ejemplo, "garnaal" en neerlandés aparece como "gamba"), usando los ids de ingredientes de Open Food Facts y un catálogo compartido entre Android e iOS.
- Nueva tarjeta para compartir: formato 4:5 con icono grande del veredicto, ficha del producto y un personaje de VeganLens distinto cada vez que compartes.

## [1.25.2 (68)] - 2026-11-11

### Añadido
- Foto de plato: reconoce muchos más alimentos (pan, arroz, sopa, sushi, carne, pescado, queso, huevo, legumbres…), muestra las kcal de cada alimento con selector de ración (pequeña, normal o grande), da un aviso orientativo animal/vegetal y permite analizar una foto de la galería.

### Corregido
- Los nombres de alimentos de la foto de plato se mostraban como claves sin traducir.

### Cambiado
- Los nombres y explicaciones de aditivos (glosario y resultado) están ahora en los 6 idiomas de la app, con un catálogo compartido entre Android e iOS.

## [1.25.1 (67)] - 2026-11-11

### Añadido
- Vuelve el personaje de la cereza a la rotación de portada y a la galería, con el nuevo dibujo.

## [1.25.0 (66)] - 2026-11-05

### Añadido
- Glosario de ingredientes y aditivos: lista con buscador de ingredientes de origen animal y números E, con su origen y alternativas vegetales; los ingredientes marcados en un resultado ahora explican por qué.
- Copia de seguridad: exporta el historial, los favoritos y la lista de la compra a un archivo JSON e impórtalo en otro dispositivo (mismo formato en Android e iOS; importar nunca borra datos).
- Compartir la lista de la compra como texto.
- Tus estadísticas: productos escaneados, reparto de veredictos, últimos 30 días y categorías más escaneadas, calculadas en el dispositivo.
- El escaneo en cadena muestra un resumen de productos aptos, no aptos, dudosos y sin datos.
- Lista de la compra: añade productos desde su resultado con el botón del carrito, márcalos y quita los ya comprados.
- Al compartir un resultado se envía una tarjeta-imagen con el veredicto, el producto y el motivo en lugar de la foto del producto.
- Los productos del historial sin información se revisan una vez al día y recibes un aviso cuando Open Food Facts añade datos.

- La captura del escáner destaca ahora la detección rápida del código y el estado de análisis dentro del flujo.

- El arte promocional del escáner usa ahora una cabecera VeganLens limpia, sin superponer texto sobre la captura antigua.

- El conjunto promocional incluye ahora una pantalla completa de resultado apto, con veredicto, confianza, evidencia, ingredientes y alérgenos.

- Las capturas de tienda de iOS usan ahora las dimensiones solicitadas de 1242×2688 px y el arte del escáner utiliza el nombre VeganLens.

### Cambiado
- Las capturas de tienda de iOS usan ahora una composición más promocional, con beneficios más claros, mejor jerarquía y un mensaje de privacidad coherente.

### Añadido
- Los análisis de productos muestran ahora una confianza explícita alta, media o baja.
- Un flujo experimental separado de foto de plato muestra alimentos probables y un rango calórico deliberadamente amplio.
- Se incluyen ocho capturas 1080×1920 para Google Play y una gráfica destacada 1024×500 como recursos de tienda.

### Eliminado
- Eliminado el personaje de las cerezas de la galería y la portada.

## [1.21.0 (52)] - 2026-09-14

### Cambiado
- La portada ahora ofrece 30 consejos de cocina y nutrición vegana en lugar de 16.
- La portada se muestra durante 7 segundos para dar tiempo a leer cada consejo.

## [1.20.0 (51)] - 2026-09-14

### Cambiado
- Los consejos de la portada ahora ofrecen trucos de cocina y nutrición vegana, y vuelven a mostrarse en español.

## [1.19.0 (50)] - 2026-09-14

### Corregido
- El modo «seguir escaneando» resuelve los productos de uno en uno, así que escanear varios seguidos ya no falla con un error de conexión.
- Cuando el servidor de Open Food Facts está ocupado se avisa de eso, en vez de dar un error de conexión genérico.

## [1.17.0 (48)] - 2026-09-11

### Cambiado
- Los productos guardados en caché siguen disponibles sin conexión y muestran su antigüedad.
- El desalojo de la caché protege los productos favoritos.

### Corregido
- Las tarjetas de ayuda del escáner mantienen un tamaño compacto y dejan libre el visor con fuentes grandes.

### Corregido
- Las tarjetas de historial y favoritos mantienen su diseño compacto al mostrar etiquetas largas de los filtros de veredicto.

## [1.16.0 (47)] - 2026-09-10

### Cambiado
- El historial y los favoritos guardan el veredicto vegano y se pueden filtrar por veredicto.
- Seguir escaneando muestra una lista limitada y sin duplicados, y el historial conserva los 300 escaneos más recientes.

## [1.15.0 (46)] - 2026-09-10

### Cambiado
- El motivo de un veredicto dudoso nombra el ingrediente y pide revisar su procedencia.
- El visor del escáner ya no queda pegado a la tarjeta de ayuda.

## [1.14.0 (45)] - 2026-09-09

- Recordatorio local opcional de B12, con la hora y la frecuencia que elijas.
- Personajes ilustrados en el onboarding y en los estados vacíos.
- Deshacer al borrar en historial y favoritos, y el veredicto ya se anuncia con lector de pantalla.
- Escáner: linterna y zoom, con zoom por pinza.
- Los aromas con nombre lácteo ya no dan veredicto no vegano: se informan como dudosos.

## [1.13.0 (44)] - 2026-09-08

- La espera del escaneo muestra la fase actual de consulta y se puede cancelar.
- La portada muestra un tip vegano distinto en cada arranque.

## [1.12.1 (43)] - 2026-09-07

### Cambiado
- Las tarjetas de impacto ambiental se simplifican y omiten las secciones sin datos.
- El desglose del Green Score vuelve al sheet del badge y Fresados ahora muestra dos fresas.
- El detalle de la galería ya no recorta a los personajes altos.

## [1.12.0 (42)] - 2026-09-04

### Añadido
- Las tarjetas de impacto ambiental ahora explican la escala y las etapas de la huella, los ajustes del Green Score, la reciclabilidad del envase y la calidad de los datos.

### Corregido
- Los productos sin datos de ingredientes ahora explican por qué no hay un veredicto vegano automático.

## [1.11.1 (41)] - 2026-09-03

### Corregido
- Los fallos de red ya no se confunden con productos inexistentes y se usa la caché offline cuando está disponible.
- El dominio de Open Products Facts ahora es correcto.
- Las subidas de fotos ya no muestran errores falsos y explican el motivo cuando fallan.

## [1.11.0 (40)] - 2026-09-02

### Añadido
- Los resultados muestran niveles de huella de carbono y estimaciones del impacto del envase y el transporte.

### Cambiado
- Las notas de las versiones se publican también en inglés, además de en español.

## [1.10.3 (38)] - 2026-09-02

### Corregido
- Los sellos veganos tienen prioridad sobre las etiquetas no veganas, las trazas de contaminación cruzada no condenan el producto y se nombran los ingredientes en conflicto.
- Las etiquetas de análisis no veganas ahora se contrastan con la lista de ingredientes antes de condenar el producto.
- La galería de mascotas mantiene visibles los apodos del detalle y la última fila frente a las barras del sistema.

## [1.10.2 (37)] - 2026-09-01

### Corregido
- Los resultados de productos usan los valores nutricionales preparados cuando Open Food Facts no tiene valores del producto tal cual se vende, e indican la base nutricional mostrada.

## [1.10.1 (36)] - 2026-09-01

### Corregido
- La huella de carbono también se lee del bloque heredado `ecoscore_data` de Open Food Facts.

## [1.10.0 (35)] - 2026-08-31

### Añadido
- El resultado del producto muestra el Green Score con su valor numérico, los niveles de nutrientes de Open Food Facts, los azúcares añadidos y la huella de carbono, indicando si está declarada en el envase o estimada a partir de Agribalyse.

## [1.8.0 (33)] - 2026-08-26
- Las mascotas de la galería ahora tienen un nombre propio.

## [1.5.0 (29)] - 2026-08-25

### Añadido
- Veintiocho personajes nuevos de la nueva lámina de ilustraciones se suman a la rotación de la portada, hasta un total de cuarenta y tres.
- Se mejora la calidad de las ilustraciones de los personajes de la portada y se redibujan sus chapitas «VEGAN».
- Una pequeña galería oculta de mascotas espera a las personas curiosas que quieran conocer a todos los personajes de la portada.
- Se añade una fila visible de agradecimientos para las personas que prueban la aplicación antes de cada versión.

## [1.4.1 (28)] - 2026-08-24

### Añadido
- Se incorpora la mascota de VeganLens como icono y una portada ilustrada rotatoria al iniciar la aplicación.

- El catálogo de aditivos de iOS queda sincronizado con Android, incluidos los códigos E de origen animal e incierto.
- Al compartir un resultado se incluye la imagen del producto cuando está disponible y se conserva el enlace de Open Food Facts.

### Cambiado
- La portada permanece visible hasta cinco segundos y sus recortes, junto con el icono recentrado, usan las ilustraciones revisadas.
- Se retira el personaje `citrus` de la rotación de la portada.
- El análisis fotográfico extrae la sección relevante, admite los seis idiomas del OCR y trata con más seguridad los envases multilingües y los compuestos alemanes.

## [1.2.0 (24)] - 2026-08-20

### Añadido
- Se incorporan los aditivos E270 y E428 al catálogo, con información sobre su origen.
- Se pueden fotografiar listas de ingredientes y analizarlas localmente con OCR editable, veredictos conservadores y avisos sobre segmentos no reconocidos.

### Cambiado
- La caché sin conexión conserva los productos durante 14 días antes de considerarlos caducados.
- Los aditivos identificados como de origen animal hacen que el producto se marque como no vegano y se muestran como causa del veredicto.

## [1.1.0 (23)] - 2026-08-12

### Cambiado
- El veredicto explica qué ingrediente lo provoca y si la conclusión procede de datos de Open Food Facts o de una detección orientativa en el texto; también reconoce sellos veganos y categorías de sustitutos de carne.
- Se comprueba con un corpus compartido que los casos clave del motor mantienen resultados coherentes.
- La normalización de ingredientes elimina el marcado HTML de Open Food Facts antes de resolver sus entidades.

## [1.0.1 (22)] - 2026-08-07

### Cambiado
- Las aportaciones a Open Food Facts se explican correctamente: no requieren cuenta ni inicio de sesión y se publican a través de la cuenta de la aplicación.
- La caché sin conexión caduca a los 60 días y los datos caducados ya no se muestran.
- Los datos nutricionales y el veredicto se leen como unidades completas con lectores de pantalla, incluyendo sus valores y unidades.
- Mejorados los procesos de distribución, pruebas automáticas, localizaciones y capturas de la aplicación; la aplicación y su documentación usan ahora el nombre VeganLens.

## [1.0.0 (20)] - 2026-08-06

### Cambiado
- El changelog y las notas de prueba de TestFlight se dividen por versión publicada.

## [0.1.2] - 2026-08-05

### Añadido
- Energía en kJ cuando el producto no aporta kilocalorías.
- Pruebas de decodificación del modelo con respuestas de ejemplo de Open Food Facts.

### Cambiado
- Ajustado el flujo de CI para asignar correctamente las compilaciones al grupo de TestFlight.
- Tiempos de espera de red más cortos y un único reintento en las lecturas; las escrituras no se reintentan.

### Corregido
- Decodificación tolerante de respuestas de Open Food Facts: un campo mal formado ya no descarta el producto completo y `nova_group` acepta número o texto.
- El estado de las contribuciones se interpreta tanto si llega como número como si llega como texto, con mensajes de error más claros.

## [0.1.1] - 2026-08-05

### Corregido
- Los valores nutricionales no se mostraban en la pantalla de resultado: ahora
  se solicita el producto completo a Open Food Facts y se aceptan valores
  numéricos entregados como texto, igual que en Android.
- Las contribuciones a Open Food Facts fallaban porque OFF ya no acepta envíos anónimos; ahora se autentican con una cuenta compartida de la app configurada por CI.

## [0.1.0] - 2026-08-04

### Añadido
- Veredicto basado en ingredientes con ajustes de accesibilidad y nuevo icono de la app.

## [0.0.2] - 2026-08-04

### Cambiado
- Ajustes del flujo de firma, exportación y validación de la distribución para el App Store.

## [0.0.1] - 2026-08-03

### Añadido
- Idiomas italiano y portugués, traducción de ingredientes en el dispositivo,
  explicaciones de puntuaciones, aviso sobre aceite de palma y widget de
  escaneo en la pantalla de inicio.
- CI de compilación para macOS en GitHub Actions.
- Email de contacto, políticas de privacidad en español e inglés en GitHub Pages y enlace desde la app.
- Renombrada la app a VeganLens, con el identificador actualizado a `com.ralvarezmar.vcheck`.
- Distribución de macronutrientes y badge de Nutri-Score en la pantalla de resultado.
- Atribución visible a Open Food Facts (ODbL), accesibilidad con subrayado/lectura de ingredientes señalados, localización completa ES/EN y licencia MIT.
- Descripción para la App Store en el README (subtítulo, texto promocional y descripción completa).
- Open Pet Food Facts como cuarta base de datos de respaldo.
- Estado de carga mientras se consultan las bases de datos.
- Resaltado por color de los ingredientes de origen animal o dudoso dentro de la lista.
- Marco de enfoque, texto de ayuda, feedback háptico y confirmación visual en el escáner.
- Estados vacíos y de error más claros, con botón "Reintentar" ante fallos de red.
- Historial en tarjetas con miniatura del producto.
- Mejor soporte de modo oscuro con colores y materiales del sistema.
- Política de privacidad (`PRIVACY.md` y página en `/docs` para GitHub Pages).

### Cambiado
- Acento lavanda en el modo oscuro, manteniendo el verde en el modo claro.
- Renombrada la app a **VeganLens**.
- Rediseño general de la interfaz: banner de veredicto con subtítulo e indicador de fuente.
- Lista de ingredientes como texto corrido; solo se resaltan los dudosos y los no aptos.
- Limpieza más robusta de los nombres de ingredientes (entidades HTML, marcadores y espacios).
- La búsqueda sigue consultando el resto de bases cuando una fuente no aporta datos veganos; "Sin datos suficientes" solo se muestra si ninguna los aporta.

## [2026-07-03]

### Añadido
- App SwiftUI para iOS 17+ con escáner de códigos de barras EAN/UPC vía AVFoundation.
- Consulta de producto a Open Food Facts (ingredientes, aditivos, alérgenos y nutrición).
- Veredicto vegano (Apto / No apto / Dudoso / Sin datos) a partir del análisis de ingredientes.
- Fuentes de respaldo Open Beauty Facts y Open Product Facts.
- Mensaje con las bases de datos consultadas cuando no hay información suficiente.
- Historial local de escaneos con SwiftData.

### Cambiado
- Redacción del veredicto a "producto apto para veganos".

### Corregido
- Las respuestas HTTP 404 se tratan como "producto no encontrado" en lugar de error de red.
