# px-banner-spring-boot-starter 开发者指南

> **模块职责**：在服务启动成功后自动打印启动横幅，内容包含应用名、Swagger 文档访问地址等关键信息，方便开发/运维快速定位服务状态。**引入后业务模块启动类无需手动编写 `log.info` 启动日志代码**。

---

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-banner-spring-boot-starter</artifactId>
</dependency>
```

> 该组件为**可选**，不影响业务功能；若业务有自定义启动信息或在控制台输出敏感内容有顾虑，可不引入。

---

## 二、启动输出示例

引入依赖后，无需任何配置，服务启动成功时自动打印（延迟 2 秒，保证在所有启动日志之后输出）：

```text
----------------------------------------------------------
    应用 'my-service' 运行成功!
    Swagger文档:    http://192.168.1.100:8080/doc.html
----------------------------------------------------------
```

- 应用名读取 `spring.application.name`
- Swagger 文档链接拼接当前机器 IP 和 `server.port`
- 日志级别为 `INFO`，使用 `lombok @Slf4j`

---

## 三、工作原理

- 通过 `BannerApplicationRunner implements ApplicationRunner` 在 Spring 完成启动后触发
- 使用 `ThreadUtil.execute` 异步延迟 2 秒输出，确保横幅在所有初始化日志之后
- 通过 `ApplicationContextAware` 获取环境信息，读取 `server.port` 和 `spring.application.name`

---

## 四、与启动类模板的配合

引入本组件后，业务模块的启动类可保持**极简**：

```java
@SpringBootApplication
public class XxxApplication {
    public static void main(String[] args) {
        SpringApplication.run(XxxApplication.class, args);
    }
}
```

**无需**再手动编写 `log.info("应用 'xxx' 运行成功...")`。框架自带服务（`px-system`、`px-auth` 等）的启动类也遵循这种简化模式。

---

## 五、注意事项

- **输出为异步**：横幅输出延迟 2 秒异步打印，若进程在 2 秒内异常退出则不会看到；但这不代表启动失败，检查之前的启动日志即可
- **Swagger 链接依赖 `server.port`**：若 `server.port` 未配置（使用随机端口），链接会显示为 `http://{ip}:null/doc.html`
- **多网卡环境**：`InetAddress.getLocalHost()` 在多网卡机器上可能返回非预期的 IP，若需指定 IP 可结合 `-Dspring.cloud.inetutils.preferred-networks=...` 配置
- **生产环境可保留**：横幅信息不涉及敏感数据，生产环境保留即可，便于运维排障
