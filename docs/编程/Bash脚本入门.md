# Bash 脚本入门

如果你写过 Dart、Java 或 Swift，可以把 Bash 理解为一种用来组织命令的语言。读构建脚本时，可以先找出真正执行构建的那一行，再向前看参数从哪里来，向后看产物怎么处理。

下面用一个本地 Android 打包脚本作例子。假设脚本保存在项目的 `tool/build_apk.sh`，项目配置了 `prod` 环境。各节的 Bash 代码按顺序组成完整脚本。

## 先学会读一条命令

在项目根目录运行：

```bash
BUILD_NAME=2.0.0 BUILD_NUMBER=42 ./tool/build_apk.sh
```

`./tool/build_apk.sh` 是要执行的文件。写在命令**前面**的两个 `名称=值`，是传给这次进程的环境变量。脚本可以读取它们，终端原来的变量值不受这条命令影响。写成 `./tool/build_apk.sh 2.0.0 42`，两个值就成了**位置参数**，需要用另一种方式读取。

### 脚本名、位置参数和参数个数

假设另一个脚本接受设备 ID，调用方式是 `./tool/run_device.sh "ABC123"`。在脚本中可以这样读取这次调用的信息：

| Bash 写法 | 这次的值 | 含义 |
| --- | --- | --- |
| `$0` | `./tool/run_device.sh` | 调用脚本时使用的名称或路径。本例使用相对路径。 |
| `$1` | `ABC123` | 脚本收到的第一个位置参数。 |
| `$#` | `1` | 脚本收到的位置参数个数，脚本名本身不计入。 |

## 启动、报错和切换目录

```bash
#!/usr/bin/env bash
set -euo pipefail

fail() { printf '%s\n' "$1" >&2; exit 1; }

[[ $# == 0 ]] || fail "用法：BUILD_NAME=2.0.0 BUILD_NUMBER=42 $0"
cd "$(dirname "$0")/.."
```

- `#!/usr/bin/env bash` 是解释器声明。直接执行有执行权限的脚本时，系统按 `PATH` 找到 Bash 来运行它，终端平时使用 zsh 也可以。
- `set -euo pipefail` 打开三个选项。`-e` 让普通命令失败时退出，`if` 或 `||` 等显式判断可以处理失败。`-u` 让读取未设置的变量报错。`-o pipefail` 让管道中任一命令失败时整个管道返回非零。本例没有管道。
- `fail() { ... }` 定义函数。函数内的 `"$1"` 是调用函数时传入的第一个参数。`printf '%s\n'` 按字符串格式输出并换行，`>&2` 把这条消息写到标准错误，`exit 1` 终止整个脚本。同行命令用 `;` 分隔。
- `[[ $# == 0 ]] || fail ...` 可以直读为“如果传了位置参数，就报错退出”。`$#` 是位置参数个数，`[[ ... ]]` 检查条件。Bash 用**退出码**表达结果：`0` 表示成功，非零表示失败。`A || B` 表示 A 失败才执行 B，`A && B` 表示 A 成功才执行 B。
- `$0` 是调用脚本时使用的名字或路径。`$(...)` 表示执行括号中的命令并取其输出。如果 `$0` 是 `./tool/build_apk.sh`，`dirname "$0"` 就输出 `./tool`，`cd` 再进入它的上一级，即项目根目录。给路径加双引号，可以让带空格的路径作为一个参数传递。

## 用数组准备参数

```bash
args=(build apk --flavor prod --release)
if [[ -n ${BUILD_NAME+x} ]]; then
  component='(0|[1-9][0-9]*)'
  [[ $BUILD_NAME =~ ^$component\.$component\.$component$ ]] ||
    fail "BUILD_NAME 须为正式版本号，例如 2.0.0。"
  args+=("--build-name=$BUILD_NAME")
fi
```

`args=(...)` 创建数组，元素用空格分隔。第一行相当于 Dart 的 `final args = ['build', 'apk', '--flavor', 'prod', '--release'];`。`args+=(...)` 相当于 `args.add(...)`，只追加参数，直到后面调用 `flutter` 时才真正打包。

`if [[ ... ]]; then ... fi` 是完整的条件块。`-n` 检查字符串是否非空。这里用 `${BUILD_NAME+x}` 区分“没有设置”和“设置成了空字符串”：

| 调用方式 | 展开结果 | 行为 |
| --- | --- | --- |
| 省略 `BUILD_NAME` | 空字符串 | 跳过这个代码块，使用项目默认版本 |
| `BUILD_NAME=2.0.0` | `x` | 检查版本名并追加参数 |
| `BUILD_NAME=` | `x` | 进入检查，空值会报错 |

`component=...` 是变量赋值，等号两边不要加空格。单引号保留原文，双引号会展开 `$变量`。`=~` 表示匹配正则表达式。`(0|[1-9][0-9]*)` 匹配一个 `0`，或一个没有前导零的正整数。把三段用 `\.` 连接，再用 `^` 和 `$` 限定首尾，就能接受 `2.0.0` 并拒绝 `02.0.0` 和 `2.0`。行尾的 `||` 表示失败时继续执行下一行的 `fail`。

## 先检查格式，再比较数字

```bash
if [[ -n ${BUILD_NUMBER+x} ]]; then
  [[ $BUILD_NUMBER =~ ^[1-9][0-9]{0,9}$ ]] && (( BUILD_NUMBER <= 2100000000 )) ||
    fail "BUILD_NUMBER 须为 1 至 2100000000 的整数。"
  args+=("--build-number=$BUILD_NUMBER")
fi
```

这段分别回答两个问题。`[[ ... =~ ... ]]` 检查输入是不是 **1 到 10 位、不以零开头的数字**；`(( ... ))` 按**整数**比较它是否超过上限。在算术表达式里可以直接写变量名 `BUILD_NUMBER`。两个检查都成功才会追加参数，所以 `42` 可以，`0`、`1.5` 和 `2100000001` 都会报错。脚本只检查本次的值，发布时要自己选用比上一版更大的构建号。

## 执行命令，读取结果

```bash
flutter "${args[@]}"
apk="$PWD/build/app/outputs/flutter-apk/app-prod-release.apk"
[[ -s "$apk" ]] || fail "未找到生成的 APK：$apk"
printf 'APK：%s\n' "$apk"
if [[ $OSTYPE == darwin* ]]; then
  open -R "$apk"
fi
```

- `flutter "${args[@]}"` 把数组中每个元素作为**独立参数**交给 Flutter。以开头的示例为例，实际执行的是 `flutter build apk --flavor prod --release --build-name=2.0.0 --build-number=42`。打包报错时，前面的 `set -e` 会让脚本在这里退出。
- `apk="$PWD/..."` 拼出产物路径。`PWD` 是当前工作目录，已由前面的 `cd` 切换到项目根目录。`[[ -s "$apk" ]]` 检查路径存在且大小大于零，下一行 `printf` 才会显示它。
- `[[ $OSTYPE == darwin* ]]` 检查系统类型是否以 `darwin` 开头。这里的 `*` 是通配符。条件成立时，macOS 命令 `open -R "$apk"` 会在 Finder 中选中该文件。

## 不打包也能练习

把上面的四段脚本按顺序保存到 `tool/build_apk.sh` 后，用 `bash -n tool/build_apk.sh` 检查语法。这个命令只解析脚本；要直接执行 `./tool/build_apk.sh`，文件还需有执行权限，可用 `chmod +x tool/build_apk.sh` 设置。

要单独理解数组，打开 Bash，复制下面三行。最后会输出两行，第二行的文件名虽然有空格，仍然是一个参数：

```bash
args=(build)
args+=("my app.apk")
printf '<%s>\n' "${args[@]}"
```

更多展开规则和错误处理细节见 GNU Bash 手册的[参数展开](https://www.gnu.org/software/bash/manual/html_node/Shell-Parameter-Expansion.html)、[数组](https://www.gnu.org/software/bash/manual/html_node/Arrays.html)和 [set 命令](https://www.gnu.org/software/bash/manual/html_node/The-Set-Builtin.html)。
