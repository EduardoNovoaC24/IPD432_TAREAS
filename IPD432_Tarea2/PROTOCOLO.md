# Protocolo UART

115200 baudios, 8N1, sin flow control. Un comando pendiente a la vez. Todo dato multibyte es little-endian. Solicitud: `A5 5A`, opcode, banco, longitud uint16, payload, CRC uint16. Escritura opcode01, longitud 1..1024, palabras de dos bytes, los cinco bits altos del segundo byte deben ser cero. Otras solicitudes tienen longitud cero. ReadVec opcode02 permite banco00/01. Operaciones 03..08 usan campo banco00 reservado.

Respuesta: `A5 5A`, opcode OR80, banco, estado, longitud uint16, payload, CRC uint16. La longitud cuenta palabras de dos bytes: cero para ACK/error, 1024 para Read/Sum/Avg, dos para Man/Euc/Dot/getCycles. Opcode04 transmite la suma entera como numerador Q11.1; opcode06 transmite Q16.8. Escalares siempre ocupan cuatro bytes.

CRC-16/CCITT-FALSE: init FFFF, polinomio1021, sin reflexión ni XOR final. Cubre desde opcode hasta fin de payload, excluye sync y CRC. ASCII `123456789` produce29B1. Estados: 00 éxito, 01 encabezado inválido, 02 CRC, 03 palabra fuera de 11 bits, 04 banco requerido sin inicializar o invalidado. Ambos bancos deben ser válidos para operaciones aritméticas.

Una escritura es directa y no atómica: un fallo invalida el banco y debe reenviarse el vector; no se restaura el contenido anterior. El banco opuesto permanece válido. Framing erróneo o un segundo de intervalo en solicitud incompleta aborta sin ACK; MATLAB detecta timeout. El cliente espera todos los bytes y comprueba CRC/estado antes de cerrar el puerto. No utiliza pausas arbitrarias. Ante tráfico malformado, detenerlo hasta timeout y reenviar una trama válida; no enviar nuevos comandos durante una respuesta.

