---
name: baja-design-system
description: >-
  Design system "Andino Nocturno" para la aplicación móvil "¡Baja!" (guía de
  transporte público urbano y combis en Cajamarca, Perú). Úsala siempre que se
  diseñe, cree o modifique cualquier pantalla, widget, bottom sheet, modal,
  estado vacío o componente UI en Flutter (`apps/mobile`) o prototipos web/Stitch
  para garantizar coherencia exacta de colores, tipografía, espaciado,
  iconografía y marca.
---

# ¡Baja! — Sistema de Diseño «Andino Nocturno»

Guía oficial de interfaz y marca para construir o extender cualquier vista de **¡Baja!** manteniendo 100% coherencia con las 7 pantallas aprobadas en `stitch/`.

## 1. Filosofía Visual y Reglas de Marca

- **Fusión «Chicha Neo-Funcional»:** El alma peruana vive en la marca (`¡Baja!` y `B!`) y en la energía de los acentos cromáticos sobre fondo oscuro. Toda la interfaz operativa es **seria, geométrica, limpia y de alto contraste** para lectura instantánea en la calle.
- **Uso exclusivo del lettering chicha:** La estética artesanal chicha se usa **únicamente** en el logotipo oficial (`assets/branding/logo_baja.png`) y el ícono de app (`assets/branding/icon_b.png`). **Nunca** uses fuentes decorativas o chicha en títulos, botones, mapas ni textos de rutas.
- **Prohibido parecerse a inDrive:** No uses botones principales verde lima ni bottom sheets blancos genéricos. La acción primaria es siempre **Fucsia Chicha (`#FF2A85`)** sobre superficies oscuras.
- **Diferenciador local (Cajamarca):** Toda vista donde aparezca una línea de combi debe ayudar a **reconocerla físicamente en la calle** mediante su franja/bloque de color, su `descripcion_visual` y su `letrero_frontal` en estilo pantalla LED.

### Assets Oficiales de Marca
- Wordmark sin fondo (Splash y header del mapa): `apps/mobile/assets/branding/logo_baja_Sinfondo.png`
- Ícono de aplicación con fondo `#121318` (Launcher / Play Store): `apps/mobile/assets/branding/icon_b.png`
- Ícono de aplicación sin fondo (Adaptive icon foreground / badges): `apps/mobile/assets/branding/icon_b_Sinfondo.png`

---

## 2. Paleta de Color (Tokens Exactos)

| Token | Hex | Flutter (`Color`) | Uso obligatorio |
| :--- | :--- | :--- | :--- |
| `negroCarbon` | `#121318` | `Color(0xFF121318)` | Fondo base de pantallas y *Bottom Sheets* |
| `mapaFondo` | `#171923` | `Color(0xFF171923)` | Fondo de contenedor de mapa oscuro |
| `grafito` | `#1D1F27` | `Color(0xFF1D1F27)` | Tarjetas, inputs, chips, botones circulares |
| `dockOscuro` | `#0B0C10` | `Color(0xFF0B0C10)` | Barra dock flotante inferior |
| `ledNegro` | `#090A0D` | `Color(0xFF090A0D)` | Caja del letrero frontal estilo LED |
| `fucsiaChicha` | `#FF2A85` | `Color(0xFFFF2A85)` | CTA principal, tab activa del dock, indicador de tab, favoritos (`favorite`), chip seleccionado |
| `amarilloSol` | `#FFD000` | `Color(0xFFFFD000)` | Badges de frecuencia (`5 min`), texto LED, ubicación del usuario, pin destacado, badge *"Más rápida"* |
| `cianElectrico` | `#22D3EE` | `Color(0xFF22D3EE)` | Trazo de ruta principal activa en mapa (con halo/brillo) |
| `azulCobalto` | `#2563EB` | `Color(0xFF2563EB)` | Trazo de ruta secundaria / color base de Línea 1 |
| `blanco` | `#FFFFFF` | `Color(0xFFFFFFFF)` | Texto principal e íconos activos |
| `grisPlata` | `#94A3B8` | `Color(0xFF94A3B8)` | Texto secundario, subtítulos, placeholders e íconos inactivos |
| `bordeSutil` | `rgba(255,255,255,0.10)` | `Color(0x1AFFFFFF)` | Borde estándar `1px` en tarjetas, inputs, dock y sheets |
| `outline` | `#334155` | `Color(0xFF334155)` | Divisores y bordes de mayor énfasis |
| `success` | `#22C55E` | `Color(0xFF22C55E)` | Estados activos / Línea 14 (texto oscuro encima) |
| `warning` | `#F59E0B` | `Color(0xFFF59E0B)` | Avisos de horario / ramales / Línea 7 |
| `error` | `#EF4444` | `Color(0xFFEF4444)` | Errores, ruta suspendida o sin conexión |

### Reglas de Contraste
- Sobre `fucsiaChicha (#FF2A85)` → texto e íconos siempre en `blanco (#FFFFFF)`.
- Sobre `amarilloSol (#FFD000)`, `cianElectrico (#22D3EE)`, `success (#22C55E)` y `warning (#F59E0B)` → texto siempre en `negroCarbon (#121318)`.

---

## 3. Tipografía

- **Títulos, encabezados y etiquetas (`headline`, `title`, `label`):** `Plus Jakarta Sans` (pesos `600`, `700`, `800`).
- **Cuerpo, descripciones y direcciones (`body`):** `Inter` (pesos `400`, `500`, `600`).
- **Números tabulares obligatorios:** Usa `FontFeature.tabularFigures()` (Flutter) / `tabular-nums` (CSS) en tarifas (`S/ 1.00`), frecuencias (`5 min`), horarios (`05:45 – 21:30`) y números de línea (`01`, `14`).

| Token | Tamaño | Line Height | Letter Spacing | Peso | Familia |
| :--- | :---: | :---: | :---: | :---: | :--- |
| `headline-lg` | `28px` | `34px` | `-0.5px` | `700` | Plus Jakarta Sans |
| `headline-md` | `20px` | `26px` | `-0.25px` | `700` | Plus Jakarta Sans |
| `title-md` | `16px` | `22px` | `0px` | `700` | Plus Jakarta Sans |
| `body-md` | `14px` | `20px` | `0px` | `400` | Inter |
| `body-sm` | `12px` | `16px` | `+0.2px` | `500` | Inter |
| `label-lg` | `14px` | `18px` | `+0.1px` | `600` | Plus Jakarta Sans |
| `label-sm` | `12px` | `14px` | `+0.4px` | `700` | Plus Jakarta Sans |

---

## 4. Geometría, Espaciado y Transiciones

### Radios de Borde (`BorderRadius`)
- `sm`: `8px` (badges compactos de ETA `5 min`)
- `md`: `12px` (botón lupa en buscador, bloque numérico de línea `01`, caja LED)
- `lg`: `16px` (tarjetas de tarifas, tarjeta de combi visual, bloques internos)
- `card`: `20px` (tarjetas principales, buscador, dock flotante, botón CTA principal)
- `sheet`: `28px` (esquinas superiores de *Bottom Sheets*)
- `full`: `9999px` (pills, chips de destinos, botones circulares `44×44`, tab activa del dock)

### Espaciado
- `pageMargin`: `16px` (margen lateral estándar en todas las vistas)
- `gutterXs`: `4px` | `gutterSm`: `8px` | `gutterMd`: `12px` | `gutterLg`: `16px` | `gutterXl`: `24px`
- Área táctil mínima: `44×44px` en botones de iconos, chips y acciones.

### Animaciones
- Cambio de estado (chips, tabs, favoritos, botones): `120ms`, `Curves.easeOut` (`ease-out`), feedback táctil `scale(0.98)` en CTA.
- Entrada de *Bottom Sheets* y modales: `220ms`, `Cubic(0.2, 0.0, 0.0, 1.0)`.

---

## 5. Componentes Canónicos (Reutilizar Siempre)

1. **Dock Flotante Inferior (`#0B0C10`):**
   - Presente en las 3 vistas raíz: **Mapa**, **Líneas** y **Favoritos**.
   - Contenedor `radius: 20`, padding `6px`, borde `bordeSutil`, 3 botones en grilla igual.
   - Tab activa: pill `radius: full`, fondo `fucsiaChicha (#FF2A85)`, texto e ícono rellenos en `blanco`. Inactivas: `grisPlata`.
2. **Barra de Búsqueda Flotante (`#1D1F27`):**
   - `radius: 20`, borde `bordeSutil`. En Home incluye botón cuadrado `44×44` (`radius: 12`) en `fucsiaChicha` a la derecha; en Catálogo usa ícono lupa `grisPlata` a la izquierda.
3. **Chips de Destinos / Filtros (`radius: full`):**
   - Inactivo: fondo `grafito`, borde `bordeSutil`, texto `blanco` (`label-sm`).
   - Activo en mapa: borde `fucsiaChicha`. Activo en filtros de catálogo: fondo sólido `fucsiaChicha` con texto `blanco`.
4. **Tarjeta de Línea (dos variantes):**
   - *Compacta (Mapa / Favoritos / Resultados):* fondo `grafito` (`radius: 20`), barra vertical lateral de color de la combi (`6px` ancho, `radius: full`), título `title-md`, letrero resumido, badge de frecuencia `amarilloSol`.
   - *Catálogo:* bloque cuadrado `48×48` (`radius: 12`) con el número (`01`, `14`) en el color de la combi + centro (nombre, mini letrero en `amarilloSol`, `descripcion_visual` en `grisPlata`) + derecha (corazón favorito + frecuencia y tarifa).
5. **Letrero de Parabrisas LED:**
   - Fondo `ledNegro (#090A0D)`, borde `amarilloSol` al 35% de opacidad, `radius: 12`, texto centrado en mayúsculas `label-sm` color `amarilloSol` con tracking amplio (`CENTRO · REAL PLAZA · UNC · BAÑOS DEL INCA`).
6. **Identificador Visual de la Combi:**
   - Tarjeta `grafito` (`radius: 16`), borde `bordeSutil`, ilustración minimalista lateral de la combi con su franja real + texto `descripcion_visual`.
7. **Botón CTA Principal:**
   - Ancho completo, altura mínima `48px` (`py: 14px`), `radius: 20`, fondo `fucsiaChicha`, texto `label-lg` en negrita `blanco`.
8. **Iconografía:**
   - Usar `Material Symbols Outlined` / `Icons.*` de Material.
   - **Convención unificada de favoritos:** usar siempre el ícono de **corazón (`Icons.favorite` / `Icons.favorite_border`) en `fucsiaChicha (#FF2A85)`** en todas las pantallas (Detalle, Catálogo y Favoritos).

---

## 6. Pantallas de Referencia del Proyecto (`stitch/`)

Antes de diseñar o implementar una vista nueva, revisa la pantalla más cercana en `stitch/`:
- Bienvenida / Splash: `stitch/baja_bienvenida.html`
- Mapa Principal (Home): `stitch/baja_mapa_principal.html`
- Detalle de Línea (Ficha de Combi): `stitch/baja_detalle_de_l_nea.html`
- Planifica tu viaje («¿Cómo llego?»): `stitch/baja_c_mo_llego.html`
- Catálogo de Líneas: `stitch/baja_cat_logo_de_l_neas.html`
- Favoritos: `stitch/baja_favoritos.html`
- Mini-ficha de Landmark: `stitch/baja_punto_de_referencia_unc.html`

---

## 7. Checklist Obligatorio al Crear una Nueva Vista

Al construir cualquier pantalla, modal o estado nuevo para **¡Baja!**, verifica:
1. **Fondo y superficies:** ¿Usa exclusivamente `negroCarbon`, `grafito`, `dockOscuro` y `ledNegro` con bordes `white/10`?
2. **Jerarquía cromática:** ¿El `fucsiaChicha` se reserva para la acción principal / estado activo y el `amarilloSol` para datos clave de transporte (frecuencia, letrero, ubicación)?
3. **Ergonomía móvil (una mano):** ¿Las acciones frecuentes y el dock quedan en el tercio inferior respetando `SafeArea` (notch y barra de gestos)?
4. **Estados completos:** ¿Incluye diseño coherente para estado vacío (*empty state*), estado de carga (*skeleton* en `grafito`) y estado sin señal/GPS si aplica?
5. **Datos reales:** ¿Conecta con `routes_metadata.json`, `landmarks.json` y los GeoJSON locales sin textos hardcodeados de relleno?
