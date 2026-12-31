# Nombre de la app

Decidido el 2026-12-31: la app se llama **Bitemark** y su logo es **la boca** (una ventana con colmillos), en todos los
tamaños. Antes se llamaba Bloody Cap. El código, los docs y la skill ya están renombrados; falta la carpeta del repo.

- Logo: `.claude/skills/bitemark-design/logos/bitemark.svg`
- Ilustración del hero: la ventana mordida. Landing de muestra en `.mocks/bitemark/` (git la ignora)
- Descartados pero guardados en la misma carpeta `logos/`: la tapa (`cap.svg`) y las otras pruebas

## Por qué cambiarlo

- La familia "Blood + captura" ya está llena: BloodSnap, Bloodshot, clottr, coagulate y otras.
- En inglés, "bloody" es una grosería suave y "cap" es jerga para "mentira".
- Un vampiro guiña a Blood sin usar su nombre.

Nadie usa "Bloody Cap" tal cual en GitHub. El problema es parecerse a los demás, no estar repetido.

## Candidatos

| Nombre | A favor | En contra |
|---|---|---|
| **Vampshot** (finalista) | Se entiende solo: vampiro + screenshot | Hay un juego chico en GitHub con ese nombre. La tapa corona deja de tener sentido |
| **Vampcap** | Conserva la tapa como marca; 0 repos | El usuario `vampcap` de GitHub está ocupado. "cap" no dice captura |
| **Dracucap** | 0 repos, simpático | Largo, y se cruza con el tema Dracula, muy conocido entre devs |
| **Snapire** | snap + vampire, suena casi igual a "vampire"; sin repos con ese nombre | Hay que oírlo para entenderlo; recuerda a Zapier. `.com` en uso |
| **Fangshot** | fang (colmillo) + screenshot; 0 repos | Menos directo que Vampshot. `.com` en uso |
| **Snapula** | snap + Dracula; 0 repos | Más chiste que marca. `.com` en uso |
| **Bitemark** (finalista) | "marca de mordida": vampiro y anotar a la vez; palabra real, fácil de recordar | No dice captura: necesita una frase al lado. 31 repos, pero el más popular tiene 1 estrella. Usuario de GitHub y `.com`, `.app`, `.dev` en uso; `getbitemark.com` y `bitemark.sh` sin DNS |

Revisado: repos y usuarios de GitHub, Homebrew, npm, búsqueda en la Mac App Store y DNS de los dominios (sin DNS no
garantiza que se pueda comprar). No revisado: marcas registradas.

Una búsqueda web no mostró una empresa de software llamada Bitemark.

Regla si se elige Bitemark: el nombre nunca va solo. Siempre "Bitemark, a screenshot tool" en el repo, el título de la
landing y los posts. Si se elige Vampshot, las anotaciones se llaman "bite marks".
