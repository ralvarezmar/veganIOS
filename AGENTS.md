## Verificación en Windows

`python scripts/check_shared_config.py` compara bytes exactos. Si falla con un árbol limpio, comprueba `git ls-files --eol`: una copia local CRLF puede diferir de los archivos LF del índice de Git que usa CI. No edites las copias sincronizadas ni sus hashes para corregir los saltos de línea.

La comprobación de traducciones de `.github/workflows/ci.yml` se puede ejecutar con Python en Windows. La compilación de iOS y las pruebas XCTest requieren Xcode en macOS.
