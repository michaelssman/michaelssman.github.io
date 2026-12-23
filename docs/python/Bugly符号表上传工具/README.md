# Bugly iOS 符号表上传工具

适用于本机任意 iOS App 的 Xcode `.xcarchive` 归档，不限定项目名称或版本。

## 开始使用

在 macOS 终端运行：

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py"
```

按提示操作：

1. 从 `~/Library/Developer/Xcode/Archives` 扫描到的列表中选择 App，可多选。
3. 选择 Bugly 官方上传工具。脚本自动检查自身目录、自身目录下的 `tools/` 和 `~/Downloads`，也检查这些目录下以 `bugly` 开头的一级子目录中的上传 JAR；找到多个候选时必须选择一份，也可用 `--tool` 指定。

## 先查看或核验

只列出本机归档，不上传：

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py" --list
```

核验所有扫描到的归档，不读取凭据、不上传：

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py" --check
```

`--check` 仅核验归档，不检查 Java 能否执行，也不检查网络。只有同时传入 `--tool` 时，才额外检查该工具 ZIP/JAR 的文件结构是否可读取；通过核验不代表工具已运行或上传服务可用。

只核验指定归档：

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py" \
  --check \
  --archive "/绝对路径/Example.xcarchive"
```

## 指定归档、工具和结果目录

将下面示例路径替换为真实路径；路径中的空格应保留在双引号内。

`--archive` 会直接使用指定的归档，不再显示 App/版本选择菜单。同一 Bundle ID 可指定多份归档，本次输入的凭据会复用。`--archive` 与 `--archives-dir` 不能同时使用。

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py" \
  --archive "/绝对路径/AppOne.xcarchive" \
  --archive "/绝对路径/AppTwo.xcarchive" \
  --tool "/绝对路径/buglyqq-upload-symbol.jar" \
  --output-dir "/Users/michael/Desktop"
```

也可扫描自定义归档根目录，`--archives-dir` 可重复：

```sh
python3 "/Users/michael/Desktop/Bugly符号表上传工具/bugly_upload.py" \
  --archives-dir "/绝对路径/归档目录一" \
  --archives-dir "/绝对路径/归档目录二"
```

| 参数 | 用途 |
| --- | --- |
| `--list` | 只列出归档，不上传 |
| `--check` | 核验指定归档；未指定时核验所有扫描到的归档，不读取凭据、不上传 |
| `--archive` | 指定 `.xcarchive` 路径，可重复 |
| `--archives-dir` | 指定扫描根目录，可重复 |
| `--tool` | 指定 Bugly 官方上传工具 ZIP 或 JAR |
| `--output-dir` | 指定脱敏结果的父目录，默认桌面 |

## 对照源码学习 Python

先看[Python 基础语法学习笔记](../Python基础语法学习笔记.md)，再按下面的顺序读 `bugly_upload.py`。只读源码即可，不需要执行上传。

1. `main()` 解析命令行，分出列举、核验与上传流程。对照[命令行参数](../Python基础语法学习笔记.md#cli)。
2. `discover_archives()` 遍历目录，`read_archive()` 读取归档信息，`Archive` 保存结果。对照[循环](../Python基础语法学习笔记.md#loops)和[数据类](../Python基础语法学习笔记.md#classes)。
3. `parse_selection()` 解析选择范围，`uuid_set()` 提取标识。对照[正则表达式](../Python基础语法学习笔记.md#data)。
4. `upload_selected()` 里的 `save_report()` 读取外层变量，`upload_one()` 管理上传子进程及清理。对照[闭包](../Python基础语法学习笔记.md#functions)和[异常处理](../Python基础语法学习笔记.md#errors)。
