# px-openfeign-spring-boot-starter 开发者指南

> **模块职责**：封装 OpenFeign 请求拦截器，自动透传用户身份 Token 及 `X-Forwarded-For` Header，并在 Feign 响应拦截器中将非成功的 `Result` 自动转换为 `GlobalException`，实现透明化的微服务间调用。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-openfeign-spring-boot-starter</artifactId>
</dependency>
```

---

## 二、框架自动处理的事项

引入后，以下行为**无需任何配置**，开箱即用：

- **全局 `@EnableFeignClients`**：`OpenFeignAutoConfiguration` 已声明 `@EnableFeignClients(basePackages = "com.zdpx.*.*.*.api")`，**业务模块启动类无需重复添加**
- **Token 自动透传**：从当前 HTTP 请求中提取 `Authentication` Header，自动附加到 Feign 请求。注意常量名虽为 `SecurityConstant.AUTHORIZATION`，其当前值仍是 `Authentication`
- **用户信息透传**：自动传递 `user-id`、`user-name` Header，被调用服务可恢复用户上下文
- **IP 透传**：自动传递 `X-Forwarded-For` Header
- **异常自动转换**：被调用方返回 `Result.code != "0"` 时，自动抛出 `GlobalException`，调用方无需手动判断 `Result.code`
- **开发环境日志全量输出**：`dev`/`test` profile 下自动启用 `Logger.Level.FULL`（输出请求 Header/Body、响应 Header/Body、耗时）

> FeignClient 包路径规范：必须放在 `com.zdpx.*.*.*.api` 包下（比如 `com.zdpx.project.{module}.api.api.RemoteXxxService`），才能被自动扫描到。

---

## 三、调用普通服务（Token 自动透传）

定义 Feign 客户端，不需要任何特殊配置：

```java
import org.springframework.cloud.openfeign.FeignClient;
import com.zdpx.pxframework.core.constant.ServiceNameConstant;

// 直接使用服务名，Token 由拦截器自动透传
@FeignClient(name = ServiceNameConstant.SYSTEM_SERVICE,
             url = ServiceNameConstant.SYSTEM_SERVICE_URL,
             contextId = "remoteXxxService")
public interface RemoteXxxService {

    @GetMapping("/xxx/{id}")
    Result<XxxVo> getById(@PathVariable("id") String id);

    @PostMapping("/xxx")
    Result<XxxVo> add(@RequestBody XxxForm form);
}
```

---

## 四、调用内部接口（@InnerAuth 保护的接口）

被调用接口加了 `@InnerAuth` 注解时，需在 Feign 方法上额外传递 `FROM_SOURCE` Header：

```java
import com.zdpx.pxframework.core.constant.SecurityConstant;

@FeignClient(name = ServiceNameConstant.SYSTEM_SERVICE,
             url = ServiceNameConstant.SYSTEM_SERVICE_URL,
             contextId = "remoteUserInfoService")
public interface RemoteUserInfoService {

    // 内部接口：需传递 FROM_SOURCE Header
    @GetMapping("/user-info/info/{userName}")
    Result<UserInfo> getByUserName(
        @PathVariable("userName") String userName,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source
    );
}

// 调用时传入 INNER 标识
UserInfo userInfo = remoteUserInfoService.getByUserName(userName, SecurityConstant.INNER);
```

---

## 五、@DisGlobalExceptionHandle — 关闭自动异常转换

默认情况下，Feign 调用返回的 `Result.code != "0"` 会被自动转换为 `GlobalException`。如果调用方需要自行处理业务错误（如判断错误码做特殊逻辑），使用此注解：

```java
@FeignClient(name = ServiceNameConstant.SYSTEM_SERVICE, contextId = "remoteCheckService")
public interface RemoteCheckService {

    // 关闭自动异常转换，由调用方手动处理 Result
    @DisGlobalExceptionHandle
    @GetMapping("/check/{id}")
    Result<Boolean> checkExists(@PathVariable("id") String id);
}

// 调用方手动处理
Result<Boolean> result = remoteCheckService.checkExists(id);
if (!CodeMsg.SUCCESS.getCode().equals(result.getCode())) {
    // 自定义处理逻辑，而非抛出异常
    log.warn("检查失败: {}", result.getMsg());
    return false;
}
return result.getData();
```

---

## 六、开启 Feign debug 日志

Spring Boot 默认日志级别为 `info`，Feign 的请求日志（级别为 `debug`）默认不显示。开发并调试时需在业务包上开启 debug：

```yaml
# bootstrap-dev.yml 或 Nacos 中的开发配置
logging:
  level:
    com.zdpx.project: debug     # 或更精确到单个项目包
```

- `dev`/`test` profile 下框架自动声明 `Logger.Level.FULL`（`OpenFeignAutoConfiguration.feignLevel()`），配合上述级别调整后可看到完整的请求/响应日志
- 生产环境保持默认 `info` 级别即可

---

## 七、多线程场景下的 Token 透传

`FeignRequestInterceptor` 从 `SecurityContextHolder` 读取用户上下文。使用框架已包装 TTL 的 `@Async` 执行器时上下文自动传播；手动线程、默认 `CompletableFuture` 或未包装的线程池需要显式设置并在 `finally` 中清理：

```java
@Async
public void asyncCallRemoteService(String id) {
    // 当前 @Async 执行器必须已包装 TTL；否则按 px-common-core 文档显式传递并清理上下文
    Result<XxxVo> result = remoteXxxService.getById(id);
}
```

---

## 八、服务名常量（ServiceNameConstant）

```java
import com.zdpx.pxframework.core.constant.ServiceNameConstant;

// 系统服务（px-system）
@FeignClient(name = ServiceNameConstant.SYSTEM_SERVICE,
             url = ServiceNameConstant.SYSTEM_SERVICE_URL)

// 认证服务（px-auth）
@FeignClient(name = ServiceNameConstant.AUTH_SERVICE,
             url = ServiceNameConstant.AUTH_SERVICE_URL)

// 文件服务（px-file）
@FeignClient(name = ServiceNameConstant.FILE_SERVICE,
             url = ServiceNameConstant.FILE_SERVICE_URL)
```

> `url` 配置为 `${px.open-feign.xxx-url:}` 格式，默认为空（使用服务注册发现）。开发调试时可在 Nacos 中配置直连地址。

---

## 九、常见使用场景

### 场景 1：调用用户信息

```java
@Resource
private RemoteUserInfoService remoteUserInfoService;

public UserInfo getUserInfo(String userId) {
    // 框架自动处理异常，无需判断 code
    return remoteUserInfoService.getById(userId).getData();
}
```

### 场景 2：调用文件下载

```java
// 引入 px-api-file 后使用 FileDownloadUtil，底层自动使用 Feign 调用
// 参见 px-api-file 模块文档
```

---

## 十、注意事项

- **启动类不要重复加 `@EnableFeignClients`**：框架已全局声明，添加后可能造成重复扫描或配置被覆盖；确保 FeignClient 在 `com.zdpx.*.*.*.api` 包路径下即可被自动扫描
- **`contextId` 避免重复**：同一个服务如果定义了多个 `@FeignClient`，必须通过 `contextId` 区分，否则启动报冲突
- **非 Web 线程中的身份上下文**：定时任务没有天然登录用户；确需以用户身份调用时，在任务入口设置明确的服务身份或用户上下文，并在 `finally` 中执行 `SecurityContextHolder.remove()`
- **异常交由边界处理**：Feign 自动转换的 `GlobalException` 继续向上抛出，由统一异常处理器转换为响应
