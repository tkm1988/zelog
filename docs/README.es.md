# zero-structured-log

[![CI](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml/badge.svg)](https://github.com/tkm1988/zero-structured-log/actions/workflows/ci.yml)

[English](../README.md) | [日本語](README.ja.md) | [简体中文](README.zh-CN.md) | Español

> [!CAUTION]
> Por las limitaciones de zero 0.3.4, zero-structured-log todavía no puede escribir logs desde un servidor HTTP.
> El logger y las utilidades de ID de solicitud funcionan, pero un servidor no tiene dónde escribir las líneas de log.
> zero-structured-log ya funciona en programas que no son servidores, como las herramientas de línea de comandos para Linux ([examples/cli](../examples/cli)).
> Las compilaciones para macOS no pueden usar el reloj ni los números aleatorios.
> zero-structured-log añadirá soporte para servidores cuando zero lo permita.
> zero también es experimental y no está listo para producción. Consulta [Limitaciones en zero 0.3.4](#limitaciones-en-zero-034).

Un logger estructurado y utilidades de ID de solicitud para [zerolang](https://github.com/vercel-labs/zerolang).
Escribe un objeto JSON por línea (JSON Lines), con varios campos y una marca de tiempo.

El `std.log` estándar solo puede escribir una clave y un valor por línea.
Con zero-structured-log puedes poner en una sola línea el ID de la solicitud, el código de estado, la duración y más.

## Ejemplo de salida

<!-- prettier-ignore -->
```json
{"time":1764460800,"level":"info","msg":"request done","request_id":"abc","status":200}
```

## Uso

Copia `src/zero_structured_log.0` en el directorio `src/` de tu paquete e impórtalo con `use zero_structured_log`.

```zero
use zero_structured_log

pub fn main(world: World) -> Void raises {
    var storage: [512]u8 = [0_u8; 512]
    var at: usize = check log_open(storage, log_info(), std.time.wallSeconds(), "request done")
    at = check log_str(storage, at, "request_id", "abc")
    at = check log_int(storage, at, "status", 200)
    at = check log_close(storage, at)
    check world.out.write(storage[..at])
}
```

- Cada función devuelve la posición después de lo que escribió. Pasa esa posición a la siguiente función.
- Si el búfer es demasiado pequeño, la función lanza un error (`raise`).
- Para filtrar por nivel, usa `log_enabled(minimum, level)`.

## API

| Función                                                     | Descripción                                                |
| ----------------------------------------------------------- | ---------------------------------------------------------- |
| `log_open(buffer, level, unix_seconds, message)`            | Abre el objeto JSON y escribe `time`, `level` y `msg`      |
| `log_str(buffer, offset, key, value)`                       | Añade un campo de texto                                    |
| `log_int(buffer, offset, key, value)`                       | Añade un campo entero (`i64`)                              |
| `log_close(buffer, offset)`                                 | Cierra el objeto JSON y añade un salto de línea            |
| `log_debug()` / `log_info()` / `log_warn()` / `log_error()` | Valores de nivel                                           |
| `log_enabled(minimum, level)`                               | Devuelve `true` si `level` es igual o superior a `minimum` |

## IDs de solicitud

`src/request_id.0` crea IDs de solicitud en formato UUID v4 (128 bits).
No depende del logger, así que puedes copiar solo el archivo que necesites.

```zero
use zero_structured_log
use request_id

var id_storage: [36]u8 = [0_u8; 36]
let id_len: usize = check request_id_new(id_storage)
at = check log_str(storage, at, "request_id", id_storage[..id_len])
```

| Función                                     | Descripción                                                                                 |
| ------------------------------------------- | ------------------------------------------------------------------------------------------- |
| `request_id_new(buffer)`                    | Escribe un UUID v4 con números aleatorios del sistema operativo y devuelve su longitud (36) |
| `request_id_format(buffer, w0, w1, w2, w3)` | Escribe un UUID v4 a partir de cuatro valores `u32`                                         |
| `request_id_len()`                          | Longitud de un UUID (36)                                                                    |
| `request_id_from_request(request, buffer)`  | Escribe un `X-Request-ID` aceptable y devuelve su longitud, o 0 si no hay ninguno           |
| `request_id_resolve(request, buffer)`       | Reutiliza `X-Request-ID` si es aceptable; si no, crea un UUID v4                            |
| `request_id_is_acceptable(value)`           | Devuelve `true` si el valor se puede reutilizar                                             |
| `request_id_header_max()`                   | Longitud máxima que se puede reutilizar (200)                                               |

- zero-structured-log no usa el `std.crypto.randomId32` estándar porque solo tiene 32 bits. Con 32 bits, la probabilidad de colisión llega al 50 % con unos 77 000 IDs.
- El runtime de zero lee los números aleatorios de `/dev/urandom`.
  - Si no puede leerlos, devuelve 0. Si los cuatro valores son 0, `request_id_new` lanza un error.
  - En Windows, los números aleatorios no son criptográficamente seguros. El runtime solo mezcla valores de un temporizador de alta resolución.

### Reutilizar X-Request-ID

zero-structured-log reutiliza tal cual el ID que asigna un balanceador de carga o un servicio anterior.

```zero
var id_storage: [200]u8 = [0_u8; 200]
let id_len: usize = check request_id_resolve(request, id_storage)
```

zero-structured-log acepta los siguientes valores. Descarta cualquier otro valor y crea un ID nuevo.

- Longitud: de 1 a 200 caracteres
- Caracteres: letras y dígitos ASCII, y `+` `/` `=` `-` `_` `@`
  - Es la unión de los caracteres que aceptan [Heroku](https://devcenter.heroku.com/articles/http-request-id) y [Rails](https://github.com/rails/rails/blob/main/actionpack/lib/action_dispatch/middleware/request_id.rb).
- A diferencia de Rails, zero-structured-log no elimina los caracteres no válidos. Al eliminarlos, dos IDs distintos podrían quedar con el mismo valor.

## Limitaciones en zero 0.3.4

| Limitación                                                                                                                                       | Cómo lo resuelve zero-structured-log                                                                                                                  |
| ------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------- |
| `use` no puede importar módulos de un paquete dependiente                                                                                        | Copia los archivos en tu paquete                                                                                                                      |
| Los módulos del mismo paquete se importan sin espacio de nombres                                                                                 | Los nombres públicos llevan el prefijo `log_`                                                                                                         |
| La compilación falla si un enum es parámetro de una función (BLD004)                                                                             | Los niveles son valores `u32`                                                                                                                         |
| `std.time.wallSeconds()` y `std.crypto.secureRandomU32()` no se pueden compilar para macOS                                                       | Se pueden compilar para `linux-musl-x64`                                                                                                              |
| Una función con `raises` no puede devolver `Span<u8>`                                                                                            | Las funciones devuelven el número de bytes escritos                                                                                                   |
| El valor alternativo de `rescue` debe tener el mismo tipo                                                                                        | Usa un literal con tipo, como `err 0_usize`                                                                                                           |
| Solo `darwin-arm64` tiene la capacidad `net` que necesita un servidor HTTP                                                                       | Todavía no se pueden compilar servidores de API para Linux                                                                                            |
| El código que usa `std.http` necesita un compilador cruzado de C (zig) para compilar para Linux                                                  | `tests/random-check.sh` lo requiere                                                                                                                   |
| Los bloques de prueba no pueden llamar a funciones que acceden a arreglos por índice                                                             | `request_id_is_acceptable` se verifica con la salida de la demo                                                                                       |
| `World` no puede ser parámetro de una función                                                                                                    | La salida se hace solo dentro de `main`                                                                                                               |
| Un programa que usa `std.http.listen` no se puede compilar como ejecutable                                                                       | Los servidores solo se inician con `zero run`, así que todavía no se pueden empaquetar en una imagen de contenedor                                    |
| Un manejador HTTP no recibe `World`, y su salida estándar se convierte en la respuesta                                                           | zero-structured-log todavía no puede escribir una línea de log por solicitud. `examples/server` devuelve la línea de log en el cuerpo de la respuesta |
| `zero run` no ejecuta `main` cuando `main` llama a `std.http.listen`                                                                             | La salida anterior a `listen`, como un log de arranque, nunca aparece                                                                                 |
| El `zero run` de un servidor se llama a sí mismo con `argv[0]` sin buscar en `PATH` ([#447](https://github.com/vercel-labs/zerolang/issues/447)) | `examples/server/run.sh` inicia zero con su ruta absoluta                                                                                             |

## Desarrollo

```sh
npm ci                   # Instala los linters
lefthook install         # Ejecuta los linters antes de cada commit (requiere lefthook, actionlint y shellcheck)
zero test                # Pruebas de la comprobación de niveles
./tests/smoke.sh         # Compara la salida de la demo con la salida esperada
./tests/random-check.sh  # Compila para Linux la creación aleatoria de IDs y la reutilización de X-Request-ID, y las ejecuta en Docker (requiere zig y Docker)
./examples/server/run.sh  # Inicia el servidor de API de ejemplo en 127.0.0.1 (solo macOS)
./examples/cli/run.sh     # Ejecuta el CLI de ejemplo que escribe logs de un trabajo (solo Linux)
./tests/cli-example.sh    # Comprueba la salida del CLI de ejemplo (en macOS, lo compila para Linux y lo ejecuta en Docker; requiere zig y Docker)
```

## Licencia

[MIT](../LICENSE)
