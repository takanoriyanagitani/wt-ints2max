#!/bin/bash

wsm=./opt.wasm
wsm=./i2max.wasm

input0() {
	printf ''
}

input1() {
	printf '4200 0000' | xxd -r -ps
}

input3() {
	(
		printf '4200 0000'
		printf '4300 0000'
		printf '4400 0000'
	) | xxd -r -ps
}

input5() {
	(
		printf '4200 0000'
		printf '4300 0000'
		printf '0032 0000'
		printf '4500 0000'
		printf '4600 0000'
	) | xxd -r -ps
}

input16384() {
	dd if=/dev/zero bs=4 count=16383 status=none |
		cat \
			- \
			<(printf '4200 0000' | xxd -r -ps)
}

input16385() {
	dd if=/dev/zero bs=4 count=16383 status=none |
		cat \
			- \
			<(
				(
					printf '4200 0000'
					printf '4300 0000'
				) | xxd -r -ps
			)
}

input16gib() {
	dd if=/dev/zero bs=1048576 count=16384 status=progress |
		cat \
			- \
			<(
				(
					printf '4000 0000'
					printf '4100 0000'
					printf '4200 0000'
					printf '0099 0000'
					printf '4400 0000'
					printf '4500 0000'
					printf '4600 0000'
				) | xxd -r -ps
			)
}

ints2max4wazero() {
	wazero run "${wsm}"
}

#input0 | ints2max4wazero | xxd
#input1 | ints2max4wazero | xxd
#input5 | ints2max4wazero | xxd
#input16384 | ints2max4wazero | xxd
#input16385 | ints2max4wazero | xxd
input16gib | ints2max4wazero | xxd
