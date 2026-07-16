---
name: px-framework
description: "涉及 px-framework Java 微服务工程任务时必须使用此 skill——写 Controller/Entity/Service/Mapper、改 pom.xml/bootstrap.yml、配置 px-* 组件之前，先从本入口导航识别任务场景，按需加载 specs/ 规范分卷与 modules/ 组件文档。"
---

# px-framework 开发规范

> **适用范围**：px-framework `1.1.x-spring-boot3` 主线（Java 17 / Spring Boot 3 / Jakarta Validation / OpenAPI 3）。
> **使用方式**：本文是**入口导航**。按任务类型查[规范分卷索引](#规范分卷索引) → 加载 `specs/` 对应文件；涉及具体组件再查[组件使用索引](#组件使用索引) → 加载 `modules/` 对应文件。
> **分层思路**：入口（本文） → 规范分卷（`specs/`，6 份） → 组件文档（`modules/`，14 份）。三层均按需加载，避免一次性把全部规则塞入上下文。

---

## 执行步骤

1. 识别本次任务涉及的全部场景，并加载每个命中的 `specs/*.md`。
2. 涉及具体组件时，再加载对应 `modules/*.md`，以组件文档确认 API 与默认行为。
3. 修改完成后逐项执行已加载分卷的检查清单；所有受影响文件均有核对结论才算完成。

---

## 规范分卷索引

按任务类型识别到某一卷后，**加载对应 `specs/*.md` 获取完整规则、代码模板与检查清单**。每行的"核心强制规则"仅为速览，用于判断是否需要进一步加载该分卷。

| 任务场景 | 加载文件 | 核心强制规则（速览） |
| --- | --- | --- |
| 新建 / 调整 Maven 工程结构、pom、启动类、api lib | [`specs/project-structure.md`](specs/project-structure.md) | 引入 `px-dependencies` BOM，子 pom **不写 `<version>`**；不重复声明框架已自动提供的发现与 Feign 扫描；`classfinal.excludes` 必含 `org.spring,io.seata,com.alibaba`；FeignClient 必须放在 `com.zdpx.*.*.api.api` 包下 |
| 命名约定、对象分层、异常、事务、工具类选型、枚举、对象转换 | [`specs/naming-and-code.md`](specs/naming-and-code.md) | HTTP/Feign 契约使用 Form/Query/Vo；业务字段条件使用 Lambda 列引用；配置集中到 `@ConfigurationProperties`；枚举实现 `BaseEnum` / `BaseIntegerEnum` |
| 写 Controller / ControllerApi、RESTful 路径、鉴权、参数校验 | [`specs/web-layer.md`](specs/web-layer.md) | Controller / ControllerApi **分离**（Swagger 注解全在 Api 接口）；操作接口必加 `@RequiresPermissions`；`@OperateLog` **只**加 Controller 方法；URL 只用名词 + 中划线；无数据返回统一 `Result<Boolean>` + `Result.success(true)` |
| 写 Entity / Mapper / Service 实现 / 查询 / 建表 / 错误码 | [`specs/data-layer.md`](specs/data-layer.md) | Entity 继承 `BaseEntity`（含数据权限继承 `BasePermissionEntity`）；Service 封装分页、Wrapper 与对象转换，不返回 Web 层 `Result`；达梦建表大写单数名词、无物理外键、无存储过程 |
| `bootstrap.yml` / Nacos 配置 / 多环境 / 生产安全开关 | [`specs/infrastructure.md`](specs/infrastructure.md) | `bootstrap.yml` 只放 Nacos 连接，业务配置全入 Nacos；namespace 填 ID（UUID）；生产关闭 Swagger；敏感项使用无默认值环境变量 |
| Git commit、代码注释、提交粒度 | [`specs/team-collaboration.md`](specs/team-collaboration.md) | 提交使用 `feat/fix/docs/style/refactor/...` 类型并保持小粒度；公开类型用标准 Javadoc 描述职责与约束，作者和日期交由 Git 记录 |

---

## 组件使用索引

遵守上述分卷规范的前提下，涉及以下场景时**按需加载** `modules/` 下对应文档获取详细配置项、完整 API 和高级用法。

### 组件对照表

| 需求场景 | 组件（artifactId） | 关键能力 | 详细文档 |
| --- | --- | --- | --- |
| 数据库访问 / 连接池 / 分页 / 自动填充 | `px-database-spring-boot-starter` | MyBatis Plus、Druid、逻辑删除、乐观锁、BaseSearch | `modules/px-database-spring-boot-starter.md` |
| 用户鉴权 / 权限注解 / 登录用户获取 | `px-security-spring-boot-starter` | 5 种安全注解、`LoginUser`、`SecurityContextHolder` | `modules/px-security-spring-boot-starter.md` |
| 操作日志 / API 请求日志 | `px-log-spring-boot-starter` | `@OperateLog`、自定义 `OperateLogFrameworkService` | `modules/px-log-spring-boot-starter.md` |
| JSON 序列化 / null 处理 / 小数精度 | `px-fastjson-spring-boot-starter` | `@DecimalFormat`、null 自动替换 | `modules/px-fastjson-spring-boot-starter.md` |
| 接口文档 | `px-swagger-spring-boot-starter` | Knife4j、`@Tag`/`@Operation` 规范、配置项 | `modules/px-swagger-spring-boot-starter.md` |
| Redis 缓存 / 分布式锁 | `px-redis-spring-boot-starter` | `RedisService`、`RedisLockService`、Key 前缀机制 | `modules/px-redis-spring-boot-starter.md` |
| 跨服务调用 | `px-openfeign-spring-boot-starter` | Token 自动透传、`@DisGlobalExceptionHandle`、多线程传播 | `modules/px-openfeign-spring-boot-starter.md` |
| 数据权限（按部门/用户过滤） | `px-data-permission-spring-boot-starter` | `@DataPermission`、`DeptDataPermissionRuleCustomizer` | `modules/px-data-permission-spring-boot-starter.md` |
| 分布式事务 | `px-seata-spring-boot-starter` | `@GlobalTransactional`、AT 模式、`undo_log` 要求 | `modules/px-seata-spring-boot-starter.md` |
| 定时任务 / 任务调度 | `px-job-spring-boot-starter` | `JobHandler`、`SchedulerManager` | `modules/px-job-spring-boot-starter.md` |
| 报表生成（Word / PDF） | `px-report-spring-boot-starter` | `WordUtil`、`WordPdfUtil`、FreeMarker 模板 | `modules/px-report-spring-boot-starter.md` |
| Nacos 注册与配置中心 | `px-nacos-spring-boot-starter` | bootstrap 模板、nacos-common.yml 结构 | `modules/px-nacos-spring-boot-starter.md` |
| 框架核心类 | `px-common-core`（内嵌） | `Result`/`PageResult`/`CodeMsg`/`GlobalException`/`BaseEntity` | `modules/px-common-core.md` |
| 启动横幅（可选） | `px-banner-spring-boot-starter` | 启动成功后自动打印应用名/Swagger 地址 | `modules/px-banner-spring-boot-starter.md` |

### 组件使用通用流程

1. **识别需求** → 在上表找到对应组件
2. **取消 `pom.xml` 注释**引入依赖（见 [`specs/project-structure.md`](specs/project-structure.md)）
3. **查阅 `modules/` 详细文档**
4. **遵守对应 `specs/` 规范**实施
5. **在 Nacos 补充业务配置**（见 [`specs/infrastructure.md`](specs/infrastructure.md)）

### 组件使用关键提醒

以下是使用各组件时**最常踩坑、必须首先知道的核心规则**（详细用法查 `modules/`）：

- **px-redis**：Key 规则 `{模块}:{资源}:{id}`，框架自动加 `zdpx:{appName}:` 前缀，**代码中不要手动加前缀**；分布式锁一律用 `executeWithLock` 自动释放，**禁用**手动 `tryLock/unlock`。
- **px-openfeign**：组件已全局 `@EnableFeignClients(basePackages = "com.zdpx.*.*.*.api")`，业务模块不重复声明；FeignClient 放在 `com.zdpx.*.*.api.api` 包下且 `contextId` 全局唯一；当前认证 Header 名为 `Authentication`（不是 `Authorization`），不得擅自改写为标准 Bearer 协议；框架管理并包装 TTL 的异步任务自动传播上下文，手动线程与默认 `CompletableFuture` 显式设置并在 `finally` 中 `remove()`。
- **px-seata**：**仅跨微服务**原子操作才用 `@GlobalTransactional`；参与服务**全部**需引入依赖且数据库需建 `undo_log` 表；与 `@Transactional` 不可混用在同一方法。
- **px-security**：当前认证 Header 为 `Authentication`，Token 前缀为 `pxadmin-`，源码不会去除 `Bearer` 前缀；业务部署显式配置 `must-login: true`；门禁 Token 使用无默认值环境变量注入；权限码格式 `{模块}:{资源}:{操作}`；非 Nacos 模式显式配置 `px.open-feign.auth-url` 和 `px.open-feign.system-url`。
- **px-log**：`@OperateLog` **只**加在 Controller 方法上；导出/下载接口设置 `logResultData = false`；普通查询接口不加。
- **px-report**：Linux 下 Word 转 PDF 中文乱码需部署目录同级加 `font/` 目录放置字体文件，或设置环境变量 `FONT_PATH`。
- **px-data-permission**：Entity 需继承 `BasePermissionEntity`（含 `deptId`，INSERT 时自动填充），并在启动类注册 `DeptDataPermissionRuleCustomizer` Bean；管理员全量操作用 `@DataPermission(enable = false)` 关闭过滤。
- **px-job**：`JobHandler` Bean 名称全局唯一；多实例防重优先使用 `executeWithLock`。手动 `tryLock(lockKey, leaseTime)` 的第二个参数是持锁时间，不是等待时间，禁止传 `0` 表达“零等待”。

---

> **提示**：本文是**入口导航**，不展开具体细节。详细规则请加载 `specs/*.md`；详细 API 请加载 `modules/*.md`。
