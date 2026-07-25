# shenzhuo_ipk

神卓互联巴比达客户端的飞牛 NAS FPK 打包项目。版本号直接从二进制启动输出中的 `客户端版本:` 字段提取，二进制是静态链接的 Linux x86_64 ELF，因此只生成 x86 平台 FPK。应用图标来自神卓官网 Logo：https://www.shenzhuohl.com/statics/img/logo2.png。

## 构建

```bash
make
```

构建会校验二进制架构、静态链接、版本、SHA-256、JSON 和 Bash 语法，再调用仓库中的 `fnpack`。产物名为 `dist/shenzhuo_ipk-<二进制版本>-x86.fpk`。如需指定打包工具：

```bash
FNPACK=/path/to/fnpack make
```

## GitHub Release

`.github/workflows/release.yml` 支持手动运行，也支持推送 `v*` 标签触发。流水线从二进制输出自动提取版本号，构建对应版本的 FPK 和 SHA-256 文件，并创建或更新同名 GitHub Release。推送标签时，标签必须与二进制版本一致，例如 `v9.4.1.0`。

## 使用

1. 在飞牛 NAS 应用中心手动安装生成的 `.fpk` 文件。
2. 在安装向导中填写神卓账号和密码。
3. 启动应用；运行日志写入应用变量目录中的 `info.log`。

客户端原始接口是 `shenzhuo <username> <password>`，密码会作为进程参数传入，可能被具有相应权限的管理员从进程列表看到。

## 更新二进制

替换 `app/bin/shenzhuo` 后执行 `make checksum && make`。构建脚本会自动更新打包副本中的版本字段。

图标源文件保存在 `assets/logo2.png`，`make icon` 会按官网 Logo 的网络标志重新生成 FPK 所需的两个尺寸。
