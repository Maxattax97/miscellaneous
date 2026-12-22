#!/usr/bin/env bash
# Report the effective SSH key exchange preference without connecting to a host.
set -u

if (($# != 1)) || [[ -z "$1" || "$1" == -* ]]; then
    printf 'Usage: %s <ssh-host-or-alias>\n' "$0" >&2
    exit 2
fi

# Report only KEX preferences, not the other details printed by ssh -G.
if ! config=$(ssh -G -o LogLevel=ERROR -- "$1"); then
    printf 'Could not evaluate the local SSH configuration.\n' >&2
    exit 2
fi

hybrid_kex() {
    case "$1" in
        mlkem768x25519-sha256 | mlkem768nistp256-sha256 | mlkem1024nistp384-sha384 | sntrup761x25519-sha512 | sntrup761x25519-sha512@openssh.com)
            return 0
            ;;
        *)
            return 1
            ;;
    esac
}

list=$(awk '$1 == "kexalgorithms" { print $2; exit }' <<< "$config")
if [[ -z "$list" ]]; then
    printf 'OpenSSH did not report an effective key exchange list.\n' >&2
    exit 2
fi

IFS=, read -r -a algorithms <<< "$list"
printf 'First configured key exchange: %s\n' "${algorithms[0]}"

if hybrid_kex "${algorithms[0]}"; then
    printf 'Hybrid post-quantum key exchange is preferred.\n'
    exit 0
fi

for algorithm in "${algorithms[@]:1}"; do
    if hybrid_kex "$algorithm"; then
        printf 'Hybrid post-quantum key exchange is offered later: %s\n' "$algorithm"
        exit 1
    fi
done

printf 'No recognized hybrid post-quantum key exchange in the effective list.\n'
exit 1
