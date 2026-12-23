# 用 Python 读写配置文件

假设你在写一个小工具：读取一行显示名称，给不同任务组合配置，再把结果写到文件里。下次运行时，程序生成的配置可以更新，用户手动改过的配置要保留。

读这类脚本时，先找入口 `main()`，再跟着数据走：**输入在哪里 → 怎样校验 → 怎样拼成文本 → 已有文件怎么办**。`if`、`for`、`**` 是 Python 语法；`Path`、`os`、`tempfile` 是标准库提供的工具。刚接触函数和缩进可以先看[基础语法学习笔记](Bugly符号表上传工具/Python基础语法学习笔记.md)。

## 1. 找入口：配置目录由谁决定？

```python
import os
import sys
from pathlib import Path


def main():
    def env(name, default):
        return os.environ.get(name) or default

    base = Path(__file__).resolve().parent
    directory = Path(env("DEMO_CONFIG_DIR", base / "config"))
    print((directory / "display.txt").resolve().as_uri())


if __name__ == "__main__":
    try:
        main()
    except (ValueError, OSError) as error:
        print("无法确定配置路径：", type(error).__name__, file=sys.stderr)
        sys.exit(1)
```

分别尝试下面三次。后两行的变量赋值只影响当次命令。

```bash
python3 demo.py
DEMO_CONFIG_DIR= python3 demo.py
DEMO_CONFIG_DIR=./custom python3 demo.py
```

假设原来没有设置这个变量，前两次输出以 `/config/display.txt` 结尾，第三次以 `/custom/display.txt` 结尾。

- 直接运行文件时，`__name__` 为 `"__main__"`，这时才调用 `main()`。通过 `import` 导入时仍会执行顶层语句，但不会进入这个分支。`env` 是定义在 `main` 内部的辅助函数。
- `__file__` 表示脚本的文件路径。`resolve()` 转为绝对路径并解析软链接，`.parent` 取上一级目录。连续写两次 `.parent` 就向上两级。`Path` 之间用 `/` 拼路径，`as_uri()` 把绝对路径转成 `file:` 地址。手动传入的相对路径则以**当前工作目录**为起点。[pathlib 路径操作](https://docs.python.org/zh-cn/3/library/pathlib.html)
- `os.environ.get(name)` 取的是字符串，变量不存在时返回 `None`。`or` 返回选中的值：左边是 `None` 或 `""` 时取默认值；`"0"` 和 `" "` 都是非空字符串，不会回退。区别是 `get(name, default)` 只在键不存在时使用默认值。
- `except (ValueError, OSError) as error` 捕获这两种异常及其子类。`file=sys.stderr` 指定标准错误输出，`sys.exit(1)` 用非零退出码通知调用方失败。示例只显示异常类型，不回显输入内容。

## 2. 读取一行：字节数、字符数和行尾

```python
from pathlib import Path
from tempfile import TemporaryDirectory


def read_label(path):
    if not path.is_file():
        raise ValueError("缺少名称文件")
    if not 1 <= path.stat().st_size <= 4096:
        raise ValueError("文件大小不合要求")

    value = path.read_bytes().decode("utf-8")
    if value.endswith("\r\n"):
        value = value[:-2]
    elif value.endswith("\n"):
        value = value[:-1]
    if not value or any(ch in value for ch in "\r\n\0"):
        raise ValueError("名称必须是非空单行文本")
    return value


with TemporaryDirectory() as folder:
    path = Path(folder) / "display.txt"
    path.write_bytes(" 茶 \r\n".encode("utf-8"))
    label = read_label(path)
    print(path.stat().st_size, len(label), repr(label))  # 7 3 ' 茶 '
```

为什么是 **7 个字节、3 个字符**？UTF-8 编码的“茶”占 3 个字节，两个空格占 2 个，回车和换行再占 2 个。去掉行尾后，剩下“空格、茶、空格”。`repr()` 方便看清演示数据的边界，不要用它打印真实凭据。

| 写法 | 怎样读 |
| --- | --- |
| `1 <= size <= 4096` | 链式比较，要求上下限同时成立。这里限制的是含行尾的文件字节数，4096 是示例约定。 |
| `read_bytes().decode("utf-8")` | 先读原始字节，再解码为字符串，保留原始行尾。反方向用 `encode()`。 |
| `value[:-2]` | 切片取开头到倒数第二个位置之前的内容，即去掉最后两个字符。先判断 `\r\n`，再判断 `\n`，只去掉一次；`strip()` 会把有意义的空格也去掉。 |
| `any(ch in value for ch in "\r\n\0")` | 生成器表达式逐个检查回车、换行、空字符。`any` 遇到一个真值就停止；`all` 则要求全部为真，例如 `all(p.is_file() for p in paths)`。 |
| `raise ValueError(...)` | 抛出异常并停止当前正常流程。仅含换行、仍有第二行、末尾只有回车，都会被拒绝；只有空格不等于空字符串。 |

**试一试**：把示例输入改为 `"第一行\n第二行\n"`。程序去掉末尾的换行后，中间仍有换行，因此抛出 `ValueError`。如果字节本身不是合法 UTF-8，`decode` 会先抛出 `UnicodeDecodeError`。它也是 `ValueError` 的子类：`isinstance(error, ValueError)` 会匹配子类，`type(error) is ValueError` 只匹配这个类型本身。异常类型本身不能保证错误消息适合公开。

## 3. 组合配置：三种“解包”怎么读？

```python
common = {"theme": "light", "size": "12"}
preview = {**common, "size": "16"}
custom = None
if custom is not None:
    preview["theme"] = custom

for name, values in (("basic", common), ("preview", preview)):
    text = "".join(key + "=" + value + "\n" for key, value in values.items())
    print("[{}]".format(name))
    print(text, end="")
```

输出：

```text
[basic]
theme=light
size=12
[preview]
theme=light
size=16
```

1. `{**common, "size": "16"}` 把公共键值展开到**新字典**，同名键以后写的为准。原字典的 `size` 仍是 `"12"`。这是浅拷贝，嵌套的可变对象仍可能共享。[字典解包规则](https://docs.python.org/zh-cn/3/reference/expressions.html#dictionary-displays)
2. `for name, values in ...` 每次取出一个二元组。第一轮 `name` 是 `"basic"`，`values` 是 `common`。`custom is not None` 只排除“没有提供值”，不会排除空字符串。
3. `for key, value in values.items()` 逐项取出字典中的键和值。`"".join(...)` 把每行拼成一个字符串，`"\n"` 是换行。`print(..., end="")` 避免末尾再多一个空行。

注意同样的大括号有不同用途：`{"theme", "size"}` 是集合，适合用 `key in names` 判断成员；`{"theme": "light"}` 是字典；`"[{}]".format(name)` 里的 `{}` 是待填入文字的位置。括号里相邻的字符串字面量会自动拼接，例如 `("a=" "1")` 等于 `"a=1"`。

上例只演示如何拼接简单键值。文件格式有自己的转义规则，值里有反斜杠、换行等字符时，不能把这个拼接式当成通用配置写入器。

## 4. 转义：为什么一个字符会写成两组 `\uXXXX`？

以 Java 的 [Properties 文本格式](https://docs.oracle.com/en/java/javase/17/docs/api/java.base/java/util/Properties.html) 为例。若要把非 ASCII 字符写成纯 ASCII 文本，可以把每个 UTF-16 编码单元写成一个反斜杠、字母 `u` 和四位十六进制数字。下面只演示这个转换，不是完整的格式转换器。

```python
def escape_text(value):
    result = []
    for char in value:
        if char in "\\ =:#!":
            result.append("\\" + char)
        elif 33 <= ord(char) <= 126:
            result.append(char)
        else:
            encoded = char.encode("utf-16-be")
            result.extend("\\u" + encoded[i:i + 2].hex()
                          for i in range(0, len(encoded), 2))
    return "".join(result)


print(escape_text("A=中😀"))  # A\=\u4e2d\ud83d\ude00
```

- `"\\"` 在 Python 源码中表示一个反斜杠。先给指定符号和空格加反斜杠，再用 `ord(char)` 取字符的 Unicode 码点，保留其余可见 ASCII 字符。
- `utf-16-be` 按大端顺序编码，即高位字节在前。`range(0, len(encoded), 2)` 从 0 开始每次前进 2，不含结束位置。`encoded[i:i + 2]` 取两个字节，`.hex()` 将其转成四位十六进制文本。
- `append` 每次加入一个片段；`extend` 把生成器产生的多个片段逐个加入列表。“中”对应 `4e2d` 一组，`😀` 对应 `d83d`、`de00` 两组。[字符串与字节操作](https://docs.python.org/zh-cn/3/library/stdtypes.html)

**转义不是加密。** 若另一个程序还会把 `${NAME}` 识别为占位符，就要区分“希望替换的引用”和“必须原样保留的文字”。Python 普通字符串不会主动展开它。需要字面值时，应按读取方的规则先保护占位符，再做文件格式转义，最后用实际的读取程序核对结果。

## 5. 写入文件：更新旧值，还是只在首次创建？

直接用 `"w"` 打开正式文件会先截断原内容。下面先在目标目录把临时文件写完、关闭，再决定怎样放到正式路径。例子要求文件系统支持硬链接。

```python
import os
import tempfile
from pathlib import Path


def save(path, text, preserve=False):
    fd, temporary = tempfile.mkstemp(prefix=path.name + ".", dir=path.parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as output:
            output.write(text)
        if preserve:
            try:
                os.link(temporary, path)
            except FileExistsError:
                pass  # 目标已存在，保留原内容；其他错误仍然上报
        else:
            os.replace(temporary, path)
    finally:
        if os.path.exists(temporary):
            os.unlink(temporary)


with tempfile.TemporaryDirectory() as folder:
    path = Path(folder) / "display.conf"
    save(path, "size=12\n", preserve=True)
    save(path, "size=16\n", preserve=True)
    print(path.read_text(encoding="utf-8"), end="")  # size=12
    save(path, "size=18\n")
    print(path.read_text(encoding="utf-8"), end="")  # size=18
```

三次调用的区别在 `preserve`。这是自定义参数，默认值为 `False`。写成 `preserve=True` 是按参数名传值。

| 调用 | 发生了什么 |
| --- | --- |
| 第一次，保留模式 | `os.link` 为写好的临时文件创建另一个名字，即硬链接。删除临时名字后，正式名字仍指向同一份内容。 |
| 第二次，保留模式 | 正式名字已存在，创建硬链接抛出 `FileExistsError`。只处理这一种预期情况，不先检查再创建，避免两步之间被其他进程抢先创建。 |
| 第三次，更新模式 | `os.replace` 用写好的文件替换原文件。成功后，原临时路径不再存在。 |

[`mkstemp`](https://docs.python.org/zh-cn/3/library/tempfile.html#tempfile.mkstemp) 返回两个值：`fd` 是已打开文件的整数编号（文件描述符），`temporary` 是路径。`with os.fdopen(...)` 管理打开的文件，离开代码块时关闭它；`finally` 负责清理仍存在的临时路径。关闭文件和删除文件名是两件事。

把临时文件放在目标目录，是为了让两个路径位于同一文件系统。在 macOS 和 Linux 上，[`os.replace`](https://docs.python.org/zh-cn/3/library/os.html#os.replace) 成功时，单个路径的切换是原子的：读取方不会看到写了一半的新文件。这不意味着多个文件会一起成功或一起回退。

### 目录权限里的 `0o` 是什么？

`0o` 表示八进制整数。

| 写法 | 作用范围 |
| --- | --- |
| `os.umask(0o077)` | 设置当前进程创建文件、目录时要屏蔽的权限，不修改原有文件。它会影响后续创建操作，不只作用于下一行。 |
| `directory.mkdir(parents=True, exist_ok=True, mode=0o700)` | 缺少父目录时一并创建，目标目录已存在时不报错。`mode` 用于新建的目标目录，不会重设已有目录的权限。 |
| `directory.chmod(0o700)` | 直接修改指定目录的权限，使所有者可读、可写、可进入。只对自己管理的目录使用。 |
