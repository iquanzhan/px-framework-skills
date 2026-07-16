# px-api-file 开发者指南

> **适用基线**：px-framework `1.1.0-spring-boot3`。
> **职责**：提供文件服务 Feign 契约、文件信息查询、上传/覆盖上传、本地临时下载和定时清理能力。

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-api-file</artifactId>
</dependency>
```

版本由 `px-dependencies` BOM 管理。调用模块需要 OpenFeign、服务发现和当前安全上下文能力正常生效。

## 二、远程接口

### 上传文件

```java
@Resource
private RemoteUploadService remoteUploadService;

public String upload(MultipartFile file) {
    Result<FileInfo> result = remoteUploadService.upload(file);
    return result.getData().getId();
}
```

`upload` 调用 `POST /file/single`，使用 `multipart/form-data`；当前契约返回 `Result<FileInfo>`。

### 覆盖文件

```java
remoteUploadService.uploadByFileId(fileId, file);
```

覆盖接口为 `POST /file/override/{fileId}`，文件 ID 保持不变。业务调用前应确认覆盖权限、文件大小和类型限制。

### 查询文件信息

```java
FileInfo fileInfo = remoteFileInfoService.detail(fileId).getData();
```

`RemoteFileInfoService.detail` 调用 `GET /file-info/{id}`。

> 当前历史契约直接返回 `FileInfo`。新增业务 API 不应照此扩散 Entity 暴露，应使用稳定 DTO/VO 承载新契约。

## 三、下载到本地临时目录

```java
String localPath = FileDownloadUtil.download(fileId);
String excelPath = FileDownloadUtil.downloadCheckFormat(fileId, "xlsx");
```

- 默认临时目录是应用工作目录下的 `./temp/`。
- 下载前先查询文件信息；本地文件不存在或 MD5 不一致时才重新下载。
- 文件服务地址优先读取 `ServiceNameConstant.FILE_SERVICE_URL` 对应配置；未配置时通过 `DiscoveryClient` 随机选择实例。
- `download(fileId, fileName)` 的 `fileName` 是本地目标路径，调用方负责防止路径穿越、重名覆盖和目录权限问题。
- 使用完成后不要长期持有临时路径；文件可能被定时任务删除。

## 四、临时文件清理

`FileTempClearTask` 默认每天 13:00 删除并重建整个 `./temp/` 目录。该自动配置通过 `AutoConfiguration.imports` 装载：

- 不在临时目录存放业务永久文件。
- 长任务读取临时文件时评估与清理任务的并发冲突，必要时复制到业务工作目录。
- 多实例分别维护各自本地临时目录。

## 五、服务与安全边界

- Feign `contextId` 分别为 `remoteUploadService`、`remoteFileInfoService`，不要定义重名客户端。
- 内部下载 URL 使用 `source=inner`，仍应依赖当前内部鉴权链路，不能把该参数当作独立安全凭据。
- 文件上传、预览和下载必须校验业务权限；不能仅凭前端传入 fileId 读取任意文件。
- 对文件名、扩展名、MIME、大小和内容分别校验；扩展名不等同于可信内容类型。
- 下载或解析异常直接表达失败，不返回空文件冒充成功。

## 六、检查清单

- [ ] 依赖未写版本号，Feign 与服务发现配置可用
- [ ] 上传/覆盖前校验权限、大小、类型和业务归属
- [ ] 下载路径不接受未经约束的外部输入
- [ ] 临时文件生命周期与每日清理任务无冲突
- [ ] 新增公开契约未继续暴露 `FileInfo` Entity
- [ ] 文件服务不可用时返回明确失败，不伪造成功结果