# 🌸 Sakura & Mint Cozy Café

<div align="center">

### ☕ Un café 3D acogedor, cinco turnos y un jardín en flor

*Prepara pedidos, cuida la reputación y abre nuevos capítulos entre madera cálida, menta y pétalos Sakura.*

🌸　🩷　🤍　🍵　🤍　🩷　🌸

**Gestión · Perspectiva 3D · Campaña para un jugador · Godot**

</div>

## ✨ El juego

Sakura & Mint Cozy Café es un juego de gestión en 3D hecho con Godot. Controla a la barista en una cafetería isométrica, recoge y procesa ingredientes, prepara recetas y sirve a los clientes antes de que se agote su paciencia. Completa cinco capítulos con metas y reglas distintas para terminar la campaña.

La cafetería, las estaciones, el mobiliario, el jardín, la iluminación y los efectos de pétalos se construyen con recursos 3D de Godot. No se necesitan paquetes ni modelos externos.

## 🌷 Características

- Escena 3D con cámara en perspectiva, interior de madera, ventanales y terraza Sakura.
- Cinco capítulos con objetivos, duración, afluencia y recetas desbloqueables.
- Clientes con pedidos, paciencia, reputación y propinas; los clientes VIP dan el doble.
- Recogida de ingredientes, procesamiento en máquinas y combinación en la estación de ensamblaje.
- Festival de pétalos, pedidos especiales cronometrados y capítulo final nocturno.
- Selector de niveles, resumen de resultados y progreso guardado localmente.
- Mejoras opcionales que reducen el tiempo de proceso de las máquinas.

## 🌸 Capítulos

| Nivel | Capítulo | Objetivo para completar |
| --- | --- | --- |
| 1 | Apertura Matutina | Ingresar **$150** en el turno y alcanzar **3,5 estrellas**. Empieza con dos mesas activas, espresso y croissant; hay pocos clientes y mucha paciencia. |
| 2 | Hora Pico del Café | Ingresar **$350** y alcanzar **4 estrellas**. Se abre el salón completo de madera y se desbloquean cappuccino, la estación de leche y el vaporizador; llegan clientes en parejas. |
| 3 | Jardín de Cerezos | Ingresar **$650** y servir al menos a un cliente en el salón y otro en la terraza. Se abre la terraza, el jarabe Sakura y el Sakura latte; los VIP del jardín dan el doble de propina. |
| 4 | Festival de Primavera | Ingresar **$1.000**, servir ambas zonas y evitar que se marche enfadado cualquier VIP. Hay más pétalos, llegadas frecuentes y menos paciencia; se desbloquea el Combo dulce. |
| 5 | Velada Nocturna de Faroles | Ingresar **$1.500** y llegar a **5 estrellas**. Se desbloquean todas las recetas y aumentan las propinas; la escena cambia a la noche, aparecen faroles y cielo estrellado, y los pedidos especiales tienen **2:30 minutos**. |

El dinero y la reputación se conservan entre capítulos. Un capítulo no completado se puede reintentar; el selector permite volver a elegir entre los niveles desbloqueados.

## 🍰 Recetas y estaciones

| Pedido | Preparación |
| --- | --- |
| Espresso | Recoge granos, procésalos en el molino y usa la cafetera espresso. |
| Croissant | Recógelo en su estación. |
| Cappuccino | Combina café molido y leche espumada en la estación de ensamblaje. |
| Sakura latte | Combina cappuccino y jarabe Sakura. |
| Combo dulce | Combina cappuccino y croissant. |

Las máquinas procesan los ingredientes antes de entregarlos. La mejora opcional cuesta **$100** y reduce el tiempo de proceso; la propina se concede cuando el cliente conserva al menos el 55% de su paciencia. Las propinas VIP se duplican.

## 🪻 Requisitos

- **Godot 4.7 o posterior**; comprobado con Godot **4.7.2**.
- Teclado para controlar a la barista y ratón para usar la interfaz.
- No requiere dependencias externas.

## 🌱 Instalación y ejecución

1. Instala Godot 4.7 o posterior.
2. Desde el gestor de proyectos de Godot, elige **Importar** o **Abrir**.
3. Selecciona `project.godot` en la carpeta del repositorio.
4. Ejecuta el proyecto con **F5**. La escena principal es `scenes/niveles/cafeteria_principal.tscn`.

## 🎮 Controles

| Acción | Teclas |
| --- | --- |
| Mover a la barista | `W`, `A`, `S`, `D` o flechas |
| Girar la cámara | Mantener clic derecho y mover el ratón |
| Interactuar con la estación, cliente u objeto cercano | `E`, `F` o `Espacio` |
| Seleccionar niveles, ver resultados y mejorar máquinas | Ratón |

Acércate a una estación para recoger o procesar ingredientes. En la estación de ensamblaje, reúne los ingredientes requeridos; luego acércate al cliente y pulsa **E**, **F** o **Espacio** para entregar el pedido.

## 💾 Guardado

El progreso se guarda localmente en `user://cafe_progress.cfg` mediante el sistema de archivos de configuración de Godot. Incluye dinero, reputación, mejora de máquinas, niveles desbloqueados y capítulos completados.

## 🧪 Pruebas

El repositorio no incluye una suite automatizada. Para comprobar el juego, abre el proyecto en Godot y ejecútalo con **F5**: verifica movimiento e interacción, prepara y entrega pedidos, y prueba el selector y los resultados de los capítulos.

---

<div align="center">

Hecho con ☕, pétalos de 🌸 y un toque de 🍵

</div>
