# HAROGIC SAStudio4 on Apple Silicon

[English](#english) · [Русский](#русский) · [中文](#中文)

> **Experimental / Экспериментально / 实验性方案**
>
> This uses HAROGIC's **Linux ARM64** application through [elfuse](https://github.com/sysprog21/elfuse), a Linux user-space compatibility layer on macOS, with a local VNC display. It is not an official macOS release. Successful operation depends on your macOS version, device, firmware and USB connection.

## English

### What has been verified

On an Apple Silicon Mac, SAStudio4 4.4.55.64 opened an E200 R3 over USB 3 and displayed a live spectrum. An independent HTRA API sweep also returned 88–108 MHz data. Other models, modes, recording, performance, accuracy and firmware updates have **not** been comprehensively verified. Calibration is device-specific; use only the files supplied with your own device.

### What you need

- Apple Silicon Mac (M1 or later), macOS 13 or newer, free disk space, and a USB 3 cable/port. Intel Macs are not covered by these steps.
- [SAStudio4 Linux AArch64](https://www.harogic.com/harogic-sastudio4/) from HAROGIC. Check its terms before redistributing it.
- [elfuse](https://github.com/sysprog21/elfuse), built and signed locally; see its current instructions and requirements (Xcode Command Line Tools, GNU objcopy, and Hypervisor entitlement).
- A Linux ARM64 userspace and libraries for SAStudio4; the successful test used Ubuntu 22.04 ARM64 files and the Linux SDK supplied by HAROGIC. This is a compatibility environment, not an installed Linux OS.
- [TigerVNC viewer](https://tigervnc.org/) and an ARM64 Linux TigerVNC/Xvnc server in the compatibility environment. The server must listen **only on localhost**.
- Your own instrument's `CalFile` directory, copied locally from its supplied flash drive. **Never commit those files or device serial numbers to a public repository.**

### Installation using the experimental installer

Download this repository, open Terminal inside its directory, and run:

```bash
bash scripts/setup.sh
```

Install the Xcode Command Line Tools (`xcode-select --install`), [Homebrew](https://brew.sh/) and Python 3.8 or later first. The installer creates `~/SAStudio-Mac`, uses Homebrew to install build tools and TigerVNC, and downloads the Ubuntu ARM64 userspace, elfuse and SAStudio4 from their respective sources. Review [the installer](scripts/setup.sh) before running it. The installation needs network access and several gigabytes of free space. It refuses to overwrite an existing installation, including a partial one. To try a separate directory, run:

```bash
SASTUDIO_HOME="$HOME/SAStudio-Mac-test" bash scripts/setup.sh
```

Use the launcher in the selected directory.

Connect the instrument and its own calibration flash drive; then double-click `~/SAStudio-Mac/Launch SAStudio.command`. Keep the Terminal window open while using SAStudio; closing the TigerVNC window ends this session and stops the components started by the launcher. On first launch, calibration files are copied locally from the attached drive. To launch again, the instrument must be connected; the flash drive is no longer needed if the correct calibration files were copied previously.

The VNC service listens on localhost without a password; other local processes or users can access the display while it runs. Use it only on a trusted Mac, and stop the server after use. A clean installation and GUI/module startup completed on the original Mac; the new installation has not yet been tested end to end with an instrument or on another Mac. Report failures with the relevant log **after removing serial numbers and personal information**. Do not upload calibration files or the installation directory.

### How the components fit together

1. Install TigerVNC and the build dependencies described by elfuse. Build elfuse using `make elfuse` and confirm the resulting binary is signed with the required Hypervisor entitlement.
2. Prepare a case-sensitive ARM64 Ubuntu userspace and the ARM64 versions of Xvnc, Qt/XCB and runtime dependencies. Follow the elfuse project’s documentation for a sysroot. The experiment used an Ubuntu 22.04 ARM64 root filesystem and the manufacturer’s ARM64 SAStudio archive.
3. Extract SAStudio within that environment. Place **your own** calibration files in `SAStudio4/bin/CalFile`; use the matching device's files. Set the USB interface in `SAStudio4/configuration/Settings.ini` and make the HAROGIC USB configuration and required runtime libraries available to the Linux application.
4. Launch Xvnc on `:3` bound to `localhost`, then launch SAStudio using elfuse with `DISPLAY=:3`, the application library directory in `LD_LIBRARY_PATH`, and software OpenGL. Connect TigerVNC to `127.0.0.1:5903`.
5. Select **Later** if the program offers a firmware update, then verify the instrument is detected and the spectrum changes when the input changes.

> These steps describe the tested approach. The automated installer completed on the original Mac, but a second Mac and a fresh end-to-end measurement have not yet been verified. Do not assume all functionality is available.

### Firmware and safety

Do **not** update device firmware through this experimental setup. The updater reported that it could not see the device, despite normal spectrum acquisition working. Use the vendor-supported Windows or Linux workflow and documentation, and preserve the calibration files. Do not disconnect power during an update already in progress.

### Troubleshooting

- **Empty VNC window:** SAStudio may still be loading; inspect `~/SAStudio-Mac/sastudio-launch.log`. A stale single-instance lock can prevent a restart. Remove only the lock belonging to a confirmed stopped instance.
- **Device not found:** check USB cable, power and the Mac’s USB device list, then check USB forwarding in elfuse and the configured HAROGIC device IDs. Close other programs using the device.
- **Missing calibration:** copy the correct device's `CalFile` directory locally; the files are not included here.
- **Firmware mismatch:** select Later. Spectrum acquisition was demonstrated despite the warning; functionality and calibration accuracy still require verification.
- **Slow or black graph:** software OpenGL and VNC add overhead; check Linux graphics dependencies and software rendering support.

## Русский

### Установка с помощью экспериментального скрипта

Скачайте этот репозиторий, откройте в его папке Терминал и выполните:

```bash
bash scripts/setup.sh
```

Предварительно установите Xcode Command Line Tools (`xcode-select --install`), [Homebrew](https://brew.sh/) и Python 3.8 или новее. Установщик создаёт `~/SAStudio-Mac`, через Homebrew устанавливает инструменты сборки и TigerVNC, затем скачивает ARM64-среду Ubuntu, elfuse и SAStudio4 из исходных источников. Перед запуском можно изучить [скрипт](scripts/setup.sh). Потребуются интернет и несколько гигабайт свободного места. Установщик не перезаписывает существующую папку, даже если предыдущая попытка прервалась. Для установки в другую папку выполните:

```bash
SASTUDIO_HOME="$HOME/SAStudio-Mac-test" bash scripts/setup.sh
```

Запускайте `.command` из выбранной папки.

Подключите прибор и флешку с его калибровкой. Затем откройте двойным нажатием `~/SAStudio-Mac/Launch SAStudio.command`. Оставьте окно Терминала открытым до конца работы. Закрытие TigerVNC завершает этот сеанс и останавливает компоненты, запущенные этим файлом. При первом запуске программа скопирует калибровочные файлы с флешки в локальную папку; если файлы уже скопированы, при следующих запусках флешка не нужна.

VNC слушает только локальный адрес без пароля: другие пользователи и процессы этого Mac могут получить доступ к окну во время работы. Используйте его на доверенном Mac и завершайте сервер после работы. На исходном Mac установка с нуля завершилась, графическая среда и модули SAStudio запустились; полный запуск новой установки с прибором и работа на втором Mac ещё не проверены. Перед публикацией журнала удаляйте из него серийные номера и личные данные; не выкладывайте калибровочные файлы или папку установки.

### Что проверено

На Mac с Apple Silicon программа SAStudio4 4.4.55.64 увидела прибор E200 R3 по USB 3 и показала спектр в реальном времени. Отдельно через HTRA API получены данные в диапазоне 88–108 МГц. Остальные модели, режимы, запись, скорость, точность и обновление прошивки полностью не проверялись.

### Что понадобится

- Mac с Apple Silicon (M1 и новее), macOS 13 или новее, USB 3 и свободным местом. Для Intel Mac этот способ не проверен.
- Официальная [SAStudio4 для Linux AArch64](https://www.harogic.com/harogic-sastudio4/).
- [elfuse](https://github.com/sysprog21/elfuse), собранный и подписанный на Mac согласно документации проекта.
- Пользовательские файлы Ubuntu 22.04 ARM64, ARM64-зависимости Xvnc/Qt и Linux SDK HAROGIC. Система Linux или виртуальная машина отдельно не устанавливается.
- [TigerVNC](https://tigervnc.org/) и локальный Xvnc. Подключение к серверу следует ограничить `localhost`.
- Папка `CalFile` с флешки именно вашего прибора. Храните её локально и не публикуйте серийные данные.

### Общая последовательность

1. Установите TigerVNC и инструменты сборки elfuse. Соберите elfuse командой `make elfuse`, проверив наличие нужного Hypervisor entitlement.
2. Подготовьте ARM64 sysroot Ubuntu и библиотеки Xvnc/Qt по документации elfuse; распакуйте в него SAStudio для Linux AArch64.
3. Скопируйте собственные калибровочные файлы в `SAStudio4/bin/CalFile`, настройте USB в `SAStudio4/configuration/Settings.ini` и обеспечьте доступность конфигурации и библиотек HAROGIC.
4. Запустите Xvnc на дисплее `:3` только для локального подключения, затем SAStudio через elfuse с `DISPLAY=:3`, путём к библиотекам программы в `LD_LIBRARY_PATH` и программным OpenGL. Подключите TigerVNC к `127.0.0.1:5903`.
5. При предложении обновить прошивку выберите **Later**. Проверьте обнаружение прибора и реакцию спектра на входной сигнал.

Установщик автоматически готовит sysroot и графические зависимости. Полный запуск новой установки с прибором и совместимость со вторым Mac пока не проверены.

### Если что-то не работает

- **Чёрное окно:** дождитесь загрузки и посмотрите журнал `~/SAStudio-Mac/sastudio-launch.log`. У завершённого экземпляра может остаться файл блокировки; удаляйте его только после проверки, что экземпляр больше не работает.
- **Прибор не найден:** проверьте кабель, питание, USB на Mac, конфигурацию HAROGIC и передачу USB в elfuse. Закройте другие программы, работающие с прибором.
- **Нет калибровки:** скопируйте локально `CalFile` именно этого прибора. В этом руководстве калибровки нет.
- **Несовпадение прошивки:** выберите Later. Обновление через этот экспериментальный способ пока ненадёжно: модуль обновления ранее не обнаружил прибор. Для обновления используйте поддерживаемые производителем Windows или Linux.
- **Медленная или чёрная трасса:** проверьте программный OpenGL и графические зависимости; VNC и программная отрисовка могут замедлять работу.

## 中文

### 实验性安装脚本

下载此仓库，在该目录中打开终端并运行：

```bash
bash scripts/setup.sh
```

请先安装 Xcode Command Line Tools（`xcode-select --install`）、[Homebrew](https://brew.sh/) 和 Python 3.8 或更新版本。脚本通过 Homebrew 安装构建工具及 TigerVNC，并从对应来源下载 Ubuntu ARM64 用户空间、elfuse 和 SAStudio4，默认安装到 `~/SAStudio-Mac`。需要网络及数 GB 空间。安装目录已存在时脚本不会覆盖；可使用 `SASTUDIO_HOME="$HOME/SAStudio-Mac-test" bash scripts/setup.sh` 指定新目录，并从该目录启动。运行前可查看 [安装脚本](scripts/setup.sh)。

连接仪器和其校准 U 盘，双击 `~/SAStudio-Mac/Launch SAStudio.command`。使用时请保持终端窗口打开；关闭 TigerVNC 将结束本次会话并停止由启动器启动的组件。首次运行会把校准文件复制到本地；以后文件存在时无需 U 盘。VNC 仅监听本机且不设密码：运行期间，本机其他用户或进程也可能访问该窗口，请仅在可信 Mac 上使用并在使用后停止服务。全新安装和图形界面及模块启动已在原 Mac 验证，但尚未在另一台 Mac 或新环境中完整测试仪器，请勿公开校准文件、序列号或安装目录。

### 已验证的范围

在 Apple Silicon Mac 上，通过 USB 3 连接 E200 R3 后，SAStudio4 4.4.55.64 显示了实时频谱；另用 HTRA API 取得了 88–108 MHz 扫描数据。其他设备、功能、精度、录制和固件更新尚未全面验证。

### 所需组件

- Apple Silicon Mac（M1 或更新）、macOS 13 或更新、USB 3 连接和足够的磁盘空间；Intel Mac 不在本指南范围内。
- HAROGIC 官方 [SAStudio4 Linux AArch64](https://www.harogic.com/harogic-sastudio4/)。
- 按官方说明构建并签名的 [elfuse](https://github.com/sysprog21/elfuse)，以及 Ubuntu 22.04 ARM64 用户空间、Qt/Xvnc 依赖和 HAROGIC Linux SDK。
- [TigerVNC](https://tigervnc.org/) 客户端与仅监听 `localhost` 的 Xvnc 服务。
- 从仪器随附 U 盘取得的专属 `CalFile`。校准文件和设备序列号应保存在本地，不要上传到公开仓库。

### 基本流程

1. 安装 TigerVNC，按照 elfuse 项目文档准备编译工具，执行 `make elfuse` 并检查 Hypervisor entitlement。
2. 准备 ARM64 Ubuntu sysroot、Xvnc/Qt 依赖并解压 Linux AArch64 版 SAStudio。
3. 将本仪器的校准文件复制到 `SAStudio4/bin/CalFile`；在 `SAStudio4/configuration/Settings.ini` 中配置 USB，并提供 HAROGIC 运行库与 USB 配置。
4. 在本机启动显示号 `:3` 的 Xvnc；通过 elfuse 启动 SAStudio，设置 `DISPLAY=:3`、应用程序的 `LD_LIBRARY_PATH` 和软件 OpenGL。使用 TigerVNC 连接 `127.0.0.1:5903`。
5. 如提示固件不匹配，选择 **Later**，然后验证设备识别和频谱。

安装脚本已在原 Mac 完成依赖准备，但尚未在其他 Mac 或新安装环境中完整验证仪器。请勿在该环境中更新固件：更新程序曾无法发现设备。固件更新请使用厂商支持的 Windows 或 Linux 环境。

## Before publishing / Перед публикацией / 发布前检查

Run `python3 scripts/check-publication.py` from this directory. It accepts only the guide and its scripts and blocks files outside the allowlist, likely device-specific calibration identifiers and private keys. If the calibration flash drive is connected, it also checks for its bare device identifier without printing it. **This is not a complete secret scanner:** review every file and do not publish the installation directory, calibration files, logs or device identifiers.

Перед публикацией выполните `python3 scripts/check-publication.py` из папки руководства. Проверка разрешает только перечисленные файлы и блокирует посторонние файлы, возможные идентификаторы калибровки и приватные ключи. Если флешка с калибровкой подключена, проверка также ищет её идентификатор без вывода самого номера. Она не находит все личные данные: дополнительно проверьте содержимое вручную и не публикуйте папку установки, калибровку, журналы или идентификаторы прибора.

发布前，在本目录运行 `python3 scripts/check-publication.py`。它只允许列出的文件，并检查可能的校准标识和私钥。如果校准 U 盘已连接，还会检查其设备标识，但不会输出该标识。此检查不能发现所有敏感信息；仍须人工检查，切勿上传安装目录、校准文件、日志或设备标识。

## Sources / Источники / 资料

- [HAROGIC SAStudio4 downloads](https://www.harogic.com/harogic-sastudio4/)
- [HAROGIC download center and SDK](https://www.harogic.com/support/download-center/)
- [elfuse source and documentation](https://github.com/sysprog21/elfuse)
- [TigerVNC](https://tigervnc.org/)
