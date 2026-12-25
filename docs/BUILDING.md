# Building Murkium

- ~~ x86-64 POSIX compliant OS (Linux, MacOS, FreeBSD, etc) or Windows with WSL with 16 GB of RAM and about 100 GB of free disk~~ As of now, only Linux is supported
- Docker with buildx, git and rsync
- A few hours for the first build

### One-time setup

Your user must be able to use Docker. Members of the `docker` group effectively have root access.

```bash
sudo usermod -aG docker "$USER"
```

Then log out and back in.

## Build and run

```bash
./build.sh
```

```bash
./run.sh
```

If a build stops partway, run the same command again and it carries on. You will not have to start all over again.

| Command | What it does |
|---|---|
| `./build.sh` | Build with our patches |
| `./build.sh --vanilla` | Build unmodified ungoogled-chromium |
| `./build.sh --clean` | Delete the source tree and build output, keep the download |
| `JOBS=6 ./build.sh` | Use fewer jobs if you run out of memory |

## Build on GitHub

On the repo's Actions tab, pick **Build**, then **Run workflow**. Expect it to take 8 to 10 hours, split over several machines. When it's done, download `murkium-linux-x64` from the bottom of the run's page, unpack it and run `murkium`.

## Update to a new version

Do this whenever upstream releases. Chromium updates usually contain security fixes, so they come before features.

1. Find the newest tag on the [upstream releases page](https://github.com/ungoogled-software/ungoogled-chromium-portablelinux/releases).
2. Switch to it, using the real tag:
   ```bash
   git -C upstream fetch --tags
   git -C upstream checkout NEW_TAG
   git -C upstream submodule update --init
   ```
3. Rebuild from clean:
   ```bash
   ./build.sh --clean
   ./build.sh
   ```
4. If it says `Patch does not apply`, fix that patch against the new source in `build/work/build/src`, then run `./build.sh` again. If `brand.py` stops with an error, upstream has moved or renamed something it changes.
5. Run `./run.sh` and check the version at `chrome://version`.
6. Update the pinned version above, refresh `LICENSES/` if upstream's changed, and commit `upstream` with any patch fixes.

To go back, check out the old tag in `upstream`, update its submodule and rebuild from clean.

The browser and its patches are pinned exactly. The build container and Rust compiler are not: upstream uses current Debian packages and stable Rust, so builds aren't bit-for-bit identical.

## Licences

Murkium's own code is [BSD-3-Clause](../LICENSE). It builds on:

- [Chromium](https://www.chromium.org/) by The Chromium Authors ([licence](../LICENSES/chromium.txt))
- [ungoogled-chromium](https://github.com/ungoogled-software/ungoogled-chromium) by The ungoogled-chromium Authors ([licence](../LICENSES/ungoogled-chromium.txt))
- [ungoogled-chromium-portablelinux](https://github.com/ungoogled-software/ungoogled-chromium-portablelinux) ([licence](../LICENSES/ungoogled-chromium-portablelinux.txt))

Chromium includes many third-party components. A built browser lists their licences at `chrome://credits`.

Murkium is not affiliated with or endorsed by Google, the Chromium project or ungoogled-chromium.
