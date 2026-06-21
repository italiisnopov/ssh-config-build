# ssh-config-build

Build a single `ssh_config` from numbered host fragments. The entry point is `bin/ssh-config-build`; fragments are plain `*.conf` files sorted by filename, so include order is visible in `ls`.

```sh
git clone https://github.com/italiisnopov/ssh-config-build.git
cd ssh-config-build
bin/ssh-config-build -f examples/fragments --stdout
```

A normal run writes the output atomically:

```sh
bin/ssh-config-build -f ~/.ssh/config.d -o ~/.ssh/config
```

Sample fragment set:

```
examples/fragments/10-base.conf
examples/fragments/20-work.conf
```

`10-base.conf` comes first. Rename a fragment to move it in the include order.

## How it works

1. Find `*.conf` files directly under the fragment directory.
2. Sort names with `LC_ALL=C` for stable order.
3. Validate each fragment starts with `Host`, `Match`, or `Include`.
4. Write a generated header, then each fragment with a filename marker.

The writer uses a temporary file and `mv`, so a failed compose does not truncate your live config.

## Fragments

A fragment is a normal ssh config block. It must begin with a directive, not a stray setting:

```
Host db-prod
    HostName db1.internal
    User dbadmin
    ProxyJump bastion
```

Comments and blank lines before the first directive are allowed. Numeric prefixes are mandatory: `10-base.conf`, `20-work.conf`, `90-local.conf`.

## Options

| Flag | Default | Purpose |
| --- | --- | --- |
| `-f, --fragments DIR` | `~/.ssh/config.d` | Fragment directory |
| `-o, --out FILE` | `~/.ssh/config` | Output file |
| `--stdout` | off | Print composed config |
| `--check` | off | Exit 1 if output would change |
| `--no-header` | off | Omit generated header |
| `-h, --help` | | Show usage |

Environment overrides: `SSH_CONFIG_D_DIR`, `SSH_CONFIG_OUT`.

## Check mode

`--check` is for dotfile CI or a pre-commit hook:

```sh
bin/ssh-config-build -f ~/.ssh/config.d -o ~/.ssh/config --check
```

Exit codes: `0` current, `1` drift or validation failure, `2` usage or missing directory.

## Development

```sh
bash -n bin/ssh-config-build lib/*.sh tests/run-tests.sh
shellcheck -S error bin/ssh-config-build lib/*.sh tests/run-tests.sh
tests/run-tests.sh
```

Tests build temporary fragment trees and cover ordering, validation, `--check`, `--stdout`, and `--no-header`.

## Limits

Only `*.conf` files at the top level are read. Nested includes are not followed. This tool composes text; it does not validate every ssh option. Keep secrets out of fragments and use `ssh-agent` or `IdentityFile` paths instead.

## License

MIT. See `LICENSE`.
