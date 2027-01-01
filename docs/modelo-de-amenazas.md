# Modelo de amenazas

*[English version](threat-model.md)*

Alcance: `Arena.sol` y la web. `Arena.sol` llama a contratos que despliega cualquiera, así que **todo bot se trata como hostil**.

## Qué protegemos

1. **Puntuación justa.** Un bot solo puntúa si le quita valor a la víctima dentro del pool.
2. **Disponibilidad.** Un bot roto o malicioso pierde su turno, nunca bloquea la arena.
3. **Integridad del ranking.** Ordenado, sin repetidos y con tamaño limitado.

No hay valor real en juego: la arena no guarda tokens ni ETH.

## Quién puede atacar

| Actor | Qué controla |
|---|---|
| Autor del bot | Todo el código que se ejecuta en los dos turnos del bot |
| Jugador | La cuenta que lanza el duelo, su límite de gas y cuándo lo envía |
| Quien propone el bloque | `block.prevrandao` y el orden de las transacciones |
| Visitante de la web | La URL, los campos y el `name()` del bot |

## Amenazas y defensas

| Amenaza | Defensa | Test |
|---|---|---|
| Abrir otro duelo durante su turno | `nonReentrant` con almacenamiento transitorio | `test_Trampa_Reentrar` |
| Gastar todo el gas para bloquear el duelo | Cada turno tiene un tope de 200.000 de gas y el duelo exige de entrada gas para el peor caso | `test_Trampa_GastarTodoElGas`, `test_Trampa_BucleInfinito` |
| Devolver datos enormes para que la arena pague por copiarlos | `call` de bajo nivel que no copia lo que devuelve el bot | `test_Trampa_BombaDeDatos` |
| Quedarse el préstamo | No puntúa si no acaba con al menos 10 aETH | `test_Trampa_QuedarseElPrestamo` |
| Vender más de lo prestado | Control de saldo y aritmética comprobada | `test_Trampa_VenderDeMas` |
| Inflar la nota con tokens de fuera | Imposible por diseño: los saldos son internos, no hay tokens | No hace falta |
| Operar fuera de turno o a través de otro contrato | Solo `activeBot` puede llamar a `sell` y `buy` | `test_Trampa_OperarFueraDeTurno`, `test_Trampa_UsarUnComplice` |
| Deshacer desde un contrato los duelos con mala suerte y repetir gratis | Quien llama debe ser `tx.origin` y no tener código, lo que también cubre constructores y cuentas EIP-7702 | `test_Trampa_RepetirHastaTenerSuerte`, `test_Trampa_DesdeUnConstructor`, `test_Trampa_CuentaConCodigoDelegado` |
| Enviar poco gas para que un bot falle | `NotEnoughGas`, y solo se guarda el mejor resultado | `test_Trampa_DarPocoGas` |
| Encarecer la ordenación con muchos bots | El ranking nunca pasa de diez puestos | `testFuzz_SiempreBienOrdenado` |
| Hacerse pasar por La Casa o inyectar HTML con `name()` | La web reconoce a La Casa por su dirección, quita caracteres invisibles, recorta el nombre y lo pinta como texto | Comprobado a mano en una copia local |
| Emitir desde un bot eventos falsos de la arena | La web solo lee los eventos emitidos por la dirección de la arena | Sin automatizar |

## Riesgos aceptados

- **Quien propone el bloque conoce antes `block.prevrandao`** y podría elegir si incluye un duelo. Es aceptable en una testnet; con premios reales haría falta un VRF o un commit-reveal.
- **Los paquetes atómicos permiten descartar duelos malos.** Un *bundle* privado puede llevar una segunda transacción que falle si la nota es baja, y entonces no entra ninguna. `tx.origin` no lo evita. El impacto es limitado: cualquiera puede ya repetir duelos pagando el gas, y la suerte no supera a un bot que calcula el ataque exacto.
- **Las copias pueden ocupar varios puestos.** Cualquiera puede volver a desplegar el bot de otra persona. En un empate exacto queda detrás del original, pero ocupa otro hueco. Si el gas de un bot depende de las órdenes, una copia podría adelantarlo.
- **Las smart accounts no pueden jugar.** Es el precio de impedir los reintentos gratis.
- **El margen de gas es menor en Sepolia que en los tests locales.** El primer duelo gastó 566.836 de gas, frente a unos 220.000 en local, aunque el gas del bot fue idéntico. La arena reserva 600.000 además de los turnos del bot. El peor caso no se ha medido en Sepolia, y conviene ampliar el margen en el próximo despliegue.
- **La web depende de un RPC público.** Si falla o miente, la página mostrará datos erróneos o incompletos. La fuente fiable es el contrato.

## Análisis estático

Slither 0.11.6 sobre `src/`: 21 avisos, ninguno de gravedad alta. Los cinco de gravedad media están revisados:

| Aviso | Valoración |
|---|---|
| `reentrancy-no-eth` en `SandwichBot.frontRun` | Solo puede llamarla el dueño y solo habla con nuestro propio pool, que no admite reentrada |
| `uninitialized-local` en `Arena.duel` | Intencionado: Solidity inicia `totalScore` a cero |
| `write-after-write` en `activeBot` | Falso positivo: el bot se ejecuta entre las dos escrituras |
| `unused-return` en `HouseBot` (dos) | Intencionado: lee su saldo directamente de la arena |

Es una revisión propia, no una auditoría independiente.
