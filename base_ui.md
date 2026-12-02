# Base Template — Standard de Marca

## Propósito

Este documento define el sistema base de diseño para todas las aplicaciones dentro de la misma jurisprudencia de marca. La tonalidad azul y la lógica visual forman parte de la esencia inmutable del producto, mientras que cada marca puede personalizar solo ciertos elementos superficiales sin romper la coherencia del sistema.

## 1. Filosofía de diseño

El sistema se construye sobre cuatro pilares:

- **Claridad**: la información financiera debe ser inmediata y legible.
- **Progresión**: el usuario siempre debe saber dónde está y cuánto le falta para llegar a su meta.
- **Feedback inmediato**: cada acción debe tener respuesta visual clara.
- **Economía visual**: sin decoración innecesaria; cada elemento cumple una función.

## 2. Esencia de marca

La esencia visual base debe mantenerse en todas las apps:

- Paleta azul como identidad principal.
- Semántica de color consistente.
- Tipografía y jerarquía estables.
- Espaciado y radios consistentes.
- Patrón de navegación fijo.
- Reglas de dark mode estables.

### 2.1 Lo que no cambia

- Paleta base azul.
- Success teal.
- Warning naranja.
- Error rojo.
- Info azul.
- Escala tipográfica.
- Sistema de espaciado.
- Radios de borde.
- Motion y feedback.
- Estructura de navegación.
- Reglas de dark mode.

### 2.2 Lo que sí cambia

- `primary500` dentro de la familia azul.
- Logo y app icon.
- Nombre de la app.
- Labels de navegación.
- Micro-ilustraciones o acentos visuales opcionales.

## 3. Tokens de color

### 3.1 Paleta primaria light

```txt
primary700  #0E2A47  ← textos oscuros, fondos CTA de máximo contraste
primary600  #163A63
primary500  #1E4A7A  ← color principal de la marca, CTA primario
primary400  #33608F
primary300  #5D84AD
primary100  #DCE8F4  ← fondos suaves, chips seleccionados
```

### 3.2 Superficies y fondos light

```txt
background               #F6F8FB
surface                  #FFFFFF
surfaceContainerLow      #F6F8FB
surfaceContainerHigh     #EAF0F7
surfaceContainerHighest  #D7E0EA
border                   #D7E0EA
```

### 3.3 Texto light

```txt
textPrimary    #102132
textSecondary  #5E6B78
```

### 3.4 Paleta primaria dark

```txt
darkPrimary500   #4C8DCC
darkPrimary400   #68A5E8  ← CTA principal en dark
darkPrimary300   #8BBBEF
darkPrimarySoft  rgba(76, 141, 204, 0.14)
```

### 3.5 Superficies y fondos dark

```txt
darkBackground               #0B1220
darkSurface                  #111B2D
darkSurfaceElevated          #16243A
darkSurfaceContainerLow      #16243A
darkSurfaceContainerHigh     #1C2E44
darkSurfaceContainerHighest  #213350
darkBorder                   rgba(215, 224, 234, 0.10)
```

### 3.6 Texto dark

```txt
darkTextPrimary    #F4F7FB
darkTextSecondary  #B4C0CF
```

### 3.7 Colores semánticos

| Rol | Color | Hex | Uso |
|---|---|---|---|
| Success | Teal | `#2FB7A4` | Ahorros, metas cumplidas, indicadores positivos |
| Warning | Naranja | `#E9A23B` | Alertas de presupuesto, pendientes |
| Error | Rojo | `#F05A67` | Gasto excedido, eliminar, descarte |
| Info | Azul | `#4C8DCC` | Tips, insights neutros, información |

### 3.8 Regla de presupuesto

```txt
< 75% usado   → Success  (#2FB7A4)
75%–90% usado → Warning  (#E9A23B)
> 90% usado   → Error    (#F05A67)
```

## 4. Tipografía

**Familia base:** `Outfit`
**Alternativas aceptables:** `Plus Jakarta Sans`, `DM Sans`

### Escala tipográfica

| Token | Tamaño | Peso | Letter-spacing | Uso |
|---|---:|---:|---:|---|
| displayLarge | 57px | 900 | -1.5 | Números grandes, impacto |
| displayMedium | 45px | 800 | -1.0 | Valores de balance principal |
| headlineLarge | 32px | 800 | -1.0 | Títulos de pantalla |
| headlineMedium | 26px | 700 | -0.5 | Secciones |
| headlineSmall | 22px | 700 | -0.3 | Sub-secciones |
| titleLarge | 20px | 700 | -0.3 | Títulos de cards |
| titleMedium | 16px | 600 | 0.0 | Labels de campos |
| titleSmall | 14px | 600 | +0.1 | Labels secundarios |
| bodyLarge | 16px | 400 | 0.0 | Texto principal |
| bodyMedium | 14px | 400 | 0.0 | Texto secundario |
| bodySmall | 12px | 400 | 0.0 | Notas, texto terciario |
| labelLarge | 14px | 600 | +0.1 | Botones, CTAs |
| labelMedium | 12px | 600 | +0.5 | Chips, tags |
| labelSmall | 11px | 700 | +0.8 | Badges, estados |

### Reglas tipográficas

- Pesos altos solo para valores numéricos y CTAs.
- Letter-spacing negativo solo en displays y headlines.
- Nunca usar letter-spacing negativo en body.
- Los labels de navegación activos pueden usar peso 700–900.

## 5. Espaciado y layout

### Unidades base

```txt
4px   micro
8px   minor
12px  small
16px  standard
20px  medium
24px  large
32px  xlarge
```

### Padding de pantalla

```txt
horizontal: 24px
top (safe area): 64px
bottom (encima del nav): 24px
```

### Gaps recomendados

- Entre chips/filtros: 8px.
- Entre botones: 12px.
- Entre secciones: 16–24px.
- Dentro de cards: 16–24px.

## 6. Bordes y radio

### Tokens de radio

```txt
radiusSm   14px  — inputs, list items
radiusMd   18px  — inputs, snackbars, FAB
radiusLg   24px  — cards, buttons, dialogs
radiusXl   32px  — bottom sheets, modales principales
radiusPill 100px — chips, tags, badges, navegación activa
```

### Grosor de bordes

```txt
border estándar: 1px
border focused:  2px (Primary500)
border error:    2px (Error)
```

## 7. Sombras y elevación

### Light theme

```txt
Card sutil:       blur 4px,  offset Y 4px,  alpha 0.04–0.05
Card prominente:  blur 10px, offset Y 5px,  alpha 0.05
Button primario:   blur 30px, offset Y 0px,  alpha 0.15
Balance card:     blur 20px, offset Y 10px, alpha 0.30
Bottom nav:       blur 40px, offset Y 10px, alpha 0.10
```

### Dark theme

- Eliminar casi todas las sombras.
- La elevación se expresa con diferencias de color entre superficies.
- Más claro = más elevado.

## 8. Componentes

### 8.1 Botón primario

```txt
height: 52px
borderRadius: 24px
background: Primary500
textColor: #FFFFFF
fontWeight: 700
fontSize: labelLarge (14px)
shadow: blur 30px, alpha 0.15, color de marca
```

### 8.2 Botón secundario

```txt
height: 52px
borderRadius: 24px
border: 1.5px (border color)
background: transparent
textColor: Primary500
```

### 8.3 Botón texto

```txt
background: transparent
textColor: Primary500
padding: mínimo
```

### 8.4 FAB

```txt
background: Primary500
borderRadius: 18px
elevation: 4
iconColor: #FFFFFF
```

### 8.5 Inputs

```txt
fillColor: surface (light) / darkSurface (dark)
borderRadius: 18px
padding H: 18px
padding V: 16px
border enabled: 1px (border color)
border focused: 2px (Primary500)
border error: 2px (Error)
labelColor: textSecondary
hintColor: textSecondary @ 60%
floatingLabel: Primary500, weight 600
prefixIconColor: textSecondary
```

### 8.6 Cards

```txt
borderRadius: 24px
elevation: 0
border: 1px (border color)
padding: 16–24px
```

### 8.7 Chips / tags

```txt
borderRadius: 100px
padding H: 12px
padding V: 6px
border: 1px (border color)
background inactive: surfaceContainerLow / darkSurfaceContainerLow
background active: primary100 (light) / darkPrimarySoft (dark)
fontSize: labelMedium (12px)
fontWeight: 600
```

### 8.8 Bottom navigation

```txt
height: 72px
margin sides: 16px
margin bottom: 24px
borderRadius: 36px
background: surface @ 85% opacity
backdropFilter: blur(12px)
icon selected: Primary500
icon unselected: textSecondary @ 40%
label selected: 900, 11px
label unselected: 500, 11px
indicator active: primary100 / darkPrimarySoft
animation: 200ms
```

### 8.9 Badge

```txt
size: 16x16px
borderRadius: 100px
background: #FF9500
textColor: #FFFFFF
fontSize: 10px
fontWeight: 700
```

### 8.10 Bento grid

```txt
columns: 2
span 1: background surface, shadow sutil
span 2: background surfaceContainerLow
borderRadius: 16px
padding: 20px
```

### 8.11 Balance card

```txt
background: gradiente Primary500 → Primary400
borderRadius: 24px
padding: 24px
shadow: blur 20px, offset Y 10px, alpha 0.30
```

### 8.12 Progress bar

```txt
borderRadius: 4px
height: 6–8px
background vacío: surfaceContainerHighest / darkSurfaceContainerLow
color: Success / Warning / Error según estado
```

### 8.13 Bottom sheets / modales

```txt
borderRadius top: 32px
background: surface / darkSurfaceElevated
elevation: 16–24
drag handle: 4x32px
```

### 8.14 Snackbar

```txt
borderRadius: 18px
behavior: floating
background: primary700 / darkSurfaceElevated
textColor: white
fontSize: 14px
```

## 9. Navegación

### Tabs principales

1. Inicio / Dashboard.
2. Actividad principal.
3. Presupuesto / Plan.
4. Análisis.
5. Perfil / Ajustes.

### Regla

- Las pantallas secundarias deben navegarse desde el contexto o el perfil.
- No deben saturar el nav principal.

## 10. Motion

### Principios

- Duración corta.
- No animar lo estructural.
- Cada animación debe comunicar cambio de estado.

### Patrones

```txt
Selección de nav item: AnimatedContainer, 200ms
Shimmer de carga: continuo
Transición de pantalla: 250ms
Bottom sheet: 300ms
Swipe confirm/discard: física
Carousel: swipe horizontal
```

## 11. Modo oscuro

### Reglas generales

1. Las sombras desaparecen casi por completo.
2. La elevación se representa con diferencias de color.
3. Los colores semánticos no cambian.
4. Los gradientes de marca se mantienen con menor opacidad.
5. Los bordes se vuelven muy sutiles.

### Equivalencias principales

| Light | Dark |
|---|---|
| background #F6F8FB | darkBackground #0B1220 |
| surface #FFFFFF | darkSurface #111B2D |
| surfaceContainerLow | darkSurfaceContainerLow #16243A |
| surfaceContainerHigh | darkSurfaceContainerHigh #1C2E44 |
| primary500 #1E4A7A | darkPrimary400 #68A5E8 |
| primary100 #DCE8F4 | darkPrimarySoft rgba(76, 141, 204, 0.14) |
| textPrimary #102132 | darkTextPrimary #F4F7FB |
| textSecondary #5E6B78 | darkTextSecondary #B4C0CF |
| border #D7E0EA | darkBorder rgba(215, 224, 234, 0.10) |

## 12. Iconografía

### Librería

- Material Icons outlined preferido.

### Colores de íconos

```txt
Primary500: acciones principales, nav activo
textSecondary: inactivos, inputs
Primary500 @ 70%: perfil y listas
Success: ahorros, confirmación
Error: eliminar, alerta crítica
Warning: precaución, pendiente
```

## 13. Engagement

### Patrones

- Badge de pendientes.
- Progreso visual de metas.
- Insights descartables.
- Swipe confirm/discard.
- Color como feedback inmediato.

## 14. Formularios

### Orden recomendado

1. Tipo de operación.
2. Título / nombre.
3. Monto + moneda.
4. Fecha.
5. Categoría.
6. Cuenta / destino.
7. Notas.

### Validación

- Normal.
- Focused.
- Error.
- Disabled.

## 15. Adaptación por marca

### No cambia

- Tipografía.
- Espaciado.
- Radios.
- Motion.
- Semántica de color.
- Layout de componentes.

### Sí cambia

- `primary500` dentro de la familia azul.
- Logo.
- App icon.
- Nombre de pantallas.

## 16. Regla de gobernanza

Este base template debe actuar como una capa central que todas las apps heredan. La esencia visual azul y la lógica de comportamiento son inmutables; cada marca solo puede ajustar los elementos permitidos por el sistema.

---

*Documento base para estandarización de marca y producto.*