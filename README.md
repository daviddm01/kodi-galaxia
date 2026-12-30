# Galaxia para Kodi

Galaxia 1.1.1 es un skin para Kodi 21 basado en Estuary, con fondo negro, tarjetas grandes y foco dorado. El inicio reúne la búsqueda, los favoritos de Kodi y seis accesos a Palantir 3. Para usar la búsqueda y los accesos, instala Palantir 3 en Kodi.

Para guardar una película o serie, abre su menú contextual con el mando y elige **Añadir a favoritos**. Dentro de Palantir 3, Galaxia muestra carteles, episodios o menús según la sección.

## Instalar en Kodi

1. Activa **Orígenes desconocidos** en Ajustes > Sistema > Add-ons.
2. Descarga [repository.galaxia-1.0.0.zip](https://raw.githubusercontent.com/daviddm01/kodi-galaxia/main/repo/repository.galaxia/repository.galaxia-1.0.0.zip) y selecciónalo en **Instalar desde un archivo ZIP**.
3. Entra en **Instalar desde repositorio > Repositorio Galaxia > Aspecto > Skin > Galaxia**. Instala o actualiza Galaxia desde ahí, aunque ya aparezca instalado.
4. Comprueba en la ficha de Galaxia que figura la versión publicada en el repositorio y que las actualizaciones automáticas están activadas.
5. Evita reinstalar el skin desde un ZIP. Si lo haces, dejará de actualizarse desde el repositorio.

Deja Kodi abierto en la tele para recibir las actualizaciones. Normalmente en un día; puede tardar dos.

## Publicar una versión

1. Edita el add-on y sube su atributo `version` en `addon.xml`.
2. Ejecuta `.\empaquetar.ps1` con Windows PowerShell 5.1. El script valida y regenera `repo/`.
3. Antes del push, instala el ZIP del skin en un Kodi 21 de prueba, selecciona Galaxia y abre Inicio y Ajustes para comprobar que se ven y funcionan bien.
4. Antes del primer commit, configura `user.name` y `user.email` solo en este repositorio con `git config --local`. Usa el correo `noreply` que aparece en tu cuenta de GitHub.
5. Haz commit de los cambios y de `repo/` y sube el commit a `main`.

## Deshacer una versión

Recupera el contenido de la última versión que funcionaba y publícalo con un número **mayor** que el de la versión problemática. Si la tele volvió a Estuary, selecciona Galaxia a mano.

## Inicio de Fire TV

`inicio/` contiene el APK publicado y el archivo `version.txt` que la app consulta para detectar actualizaciones. El código de la app Inicio está en el proyecto del lanzador, fuera de este repositorio.

Cuando haya una actualización, Inicio mostrará un aviso. Pulsa **OK** en el aviso y confirma la instalación con el mando cuando lo pida Fire TV.

1. Sube `versionCode` y actualiza `versionName` en `AndroidManifest.xml` del lanzador.
2. Desde el proyecto del lanzador, ejecuta `.\build.ps1` con Windows PowerShell 5.1 y prueba el APK firmado en la tele.
3. Ejecuta `.\publicar.ps1` para actualizar el APK y `version.txt` en `inicio/`.
4. Haz commit de los cambios en `inicio/` y sube el commit a `main`. Espera unos minutos a que se actualice la caché de GitHub.

Para volver atrás, recupera el código de la última versión que funcionaba, asigna un `versionCode` mayor que el publicado y vuelve a compilar, probar y publicar.

## Créditos

Estuary, de phil65 e Ichabod Fletchman (Team Kodi). Fotografía de NGC 3274 por ESA/Hubble & NASA, D. Calzetti. Consulta [LICENSE.txt](LICENSE.txt) para ver las licencias y el crédito completo.
