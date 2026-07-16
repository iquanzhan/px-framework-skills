# px-framework-skills

> 为 AI 编码助手提供的 **px-framework 公共框架开发规范技能资产**。把这份仓库挂载到你的 AI 编码工具后，AI 生成的代码会天然遵循项目结构、命名、接口分层、异常处理、组件用法等团队约定。
---

## 兼容范围

| 项目 | 当前口径 |
| --- | --- |
| px-framework | `1.1.x-spring-boot3` 主线；当前核对版本为 `1.1.0-spring-boot3` |
| Java | 17 |
| Spring Boot | 3.4.x；当前核对版本为 3.4.4 |
| 校验 API | `jakarta.validation.*` |
| 接口文档 | OpenAPI 3 / `io.swagger.v3.*` |

JDK 8 / Spring Boot 2 分支使用独立 Skill；本仓库统一采用 Jakarta Validation 和 OpenAPI 3。

---

## 工作机制

当你在 AI 编码工具中接入本仓库后：

1. AI 启动或进入"涉及 px-framework 的任务"时，**自动加载** `SKILL.md`。这是一个精简的**入口导航**，包含两张索引表：**规范分卷索引** 和 **组件使用索引**。
2. AI 按任务类型（写 Controller / 写 Entity / 改 pom / 改 bootstrap.yml / Git commit 等）从规范分卷索引识别到对应的 `specs/*.md`，再**按需加载**该分卷获取完整规则、代码模板和检查清单。
3. 当需求触发某个具体能力（如"要写一个 Redis 缓存"、"要加分布式事务"），AI 再按组件使用索引找到对应的 `px-*-spring-boot-starter`，按需加载 `modules/` 下对应文档。
4. AI 在生成代码前会交叉确认：依赖不带版本号、包路径符合 `com.zdpx.project.{module}` 规范、Entity 继承 `BaseEntity`、Controller 分层、异常使用 `CodeMsg`/`GlobalException` 等约束。

这种"**入口导航 + 规范分卷 + 组件文档**"的三层分层结构，避免把所有细节一次性塞进上下文，又确保 AI 在该查时一定能查到。

---

## 接入方式

```shell
npx skills add https://github.com/iquanzhan/px-framework-skills.git
```

## 典型使用流程

当 AI 接到一个 "在 px-framework 项目上写需求" 的任务时，期望的处理链路：

1. **识别领域** —— 看到 Java 业务代码、pom.xml、bootstrap.yml、`com.zdpx.project.*` 包 → 触发本 skill。
2. **读取入口导航** —— 加载 `SKILL.md`，从两张索引表判断本次任务需要哪些 `specs/` 分卷和 `modules/` 组件文档。
3. **加载对应规范分卷** —— 根据任务类型加载 `specs/*.md`（如写 Controller 就加载 `web-layer.md`，写 Entity 就加载 `data-layer.md`）。
4. **需求 → 组件映射** —— 根据用户需求（如"加 Redis 缓存"），在 SKILL.md 的**组件对照表**找到 `px-redis-spring-boot-starter`。
5. **按需深潜组件文档** —— 只在涉及到的组件上加载 `modules/px-redis-spring-boot-starter.md`，避免上下文爆炸。
6. **核对关键提醒** —— 查看 SKILL.md 的**组件使用关键提醒**（如 Redis Key 不手动加前缀、分布式锁用 `executeWithLock`）。
7. **生成代码** —— 依赖不写 `<version>`、HTTP/Feign 使用 Form/Query/Vo、Entity 保持在数据层、Javadoc 描述职责与约束。
8. **自检** —— 对照已加载分卷的检查清单，逐项记录核对结论；所有受影响文件均已覆盖才算完成。

这是**强制工作流**，不是建议。跳过任一层的索引，就等于让 AI 凭记忆写框架调用，大概率踩坑。

---

## 内容一览

### 入口导航：`SKILL.md`

精简的入口文档，只包含两张索引表和组件使用关键提醒：

- **规范分卷索引** —— 按任务场景指向 `specs/` 下对应分卷
- **组件使用索引** —— 16 个 `px-*` 组件的场景对照表
- **组件使用关键提醒** —— 各组件最易踩坑的核心规则速查

### 规范分卷：`specs/`

按任务类型拆分的 6 份分卷，AI 根据场景按需加载：

| 分卷 | 加载时机 | 内容概要 |
| --- | --- | --- |
| [`specs/project-structure.md`](specs/project-structure.md) | 新建 / 调整 Maven 工程、pom、启动类、api lib | 父子 Maven 工程、`spring.application.name` 唯一性、包名、pom 模板、api lib 结构 |
| [`specs/naming-and-code.md`](specs/naming-and-code.md) | 命名、异常、事务、数据查询、工具类选型 | Controller/Service 方法名、对象命名、`GlobalException`、`LambdaQueryWrapper`、MapStruct、`@ConfigurationProperties`、`BaseEnum` |
| [`specs/web-layer.md`](specs/web-layer.md) | 写 Controller / ControllerApi / 权限 / 参数校验 | Controller/ControllerApi 双层拆分、`@RequiresPermissions`、`@OperateLog`、RESTful 路径、`@InnerAuth`、校验分组、`ValidateList` |
| [`specs/data-layer.md`](specs/data-layer.md) | 写 Entity / Mapper / Service / 建表 / 错误码 | `BaseEntity` / `BasePermissionEntity`、`BaseSearch`、MyBatis Plus、Service 模板、达梦建表规范、错误码命名空间 |
| [`specs/infrastructure.md`](specs/infrastructure.md) | 写 bootstrap.yml / Nacos 配置 / 多环境 | bootstrap.yml 三文件分离、Nacos 配置文件组织、`{appName}.yml` 典型内容、生产安全开关 |
| [`specs/team-collaboration.md`](specs/team-collaboration.md) | Git commit / Java 类型注释 | commit 类型前缀、提交粒度、职责与约束型 Javadoc |

### 组件库：`modules/`

下面 14 个组件按需加载，AI 只在命中对应场景时才读取：

| 组件（artifactId） | 关键能力 | 详细文档 |
| --- | --- | --- |
| `px-common-core` | `Result` / `PageResult` / `CodeMsg` / `GlobalException` / `BaseEntity` 等核心类 | [modules/px-common-core.md](modules/px-common-core.md) |
| `px-database-spring-boot-starter` | MyBatis Plus、Druid、逻辑删除、乐观锁、`BaseSearch` 分页 | [modules/px-database-spring-boot-starter.md](modules/px-database-spring-boot-starter.md) |
| `px-security-spring-boot-starter` | 5 种安全注解、`LoginUser`、`SecurityContextHolder` | [modules/px-security-spring-boot-starter.md](modules/px-security-spring-boot-starter.md) |
| `px-log-spring-boot-starter` | `@OperateLog`、自定义 `OperateLogFrameworkService` | [modules/px-log-spring-boot-starter.md](modules/px-log-spring-boot-starter.md) |
| `px-fastjson-spring-boot-starter` | `@DecimalFormat`、null 自动替换 | [modules/px-fastjson-spring-boot-starter.md](modules/px-fastjson-spring-boot-starter.md) |
| `px-swagger-spring-boot-starter` | Knife4j、`@Tag` / `@Operation` 规范 | [modules/px-swagger-spring-boot-starter.md](modules/px-swagger-spring-boot-starter.md) |
| `px-redis-spring-boot-starter` | `RedisService`、`RedisLockService`、Key 前缀机制 | [modules/px-redis-spring-boot-starter.md](modules/px-redis-spring-boot-starter.md) |
| `px-openfeign-spring-boot-starter` | Token 自动透传、`@DisGlobalExceptionHandle`、多线程传播 | [modules/px-openfeign-spring-boot-starter.md](modules/px-openfeign-spring-boot-starter.md) |
| `px-data-permission-spring-boot-starter` | `@DataPermission`、`DeptDataPermissionRuleCustomizer` | [modules/px-data-permission-spring-boot-starter.md](modules/px-data-permission-spring-boot-starter.md) |
| `px-seata-spring-boot-starter` | `@GlobalTransactional`、AT 模式、`undo_log` 要求 | [modules/px-seata-spring-boot-starter.md](modules/px-seata-spring-boot-starter.md) |
| `px-job-spring-boot-starter` | `JobHandler`、`SchedulerManager` | [modules/px-job-spring-boot-starter.md](modules/px-job-spring-boot-starter.md) |
| `px-report-spring-boot-starter` | `WordUtil`、`WordPdfUtil`、FreeMarker 模板 | [modules/px-report-spring-boot-starter.md](modules/px-report-spring-boot-starter.md) |
| `px-nacos-spring-boot-starter` | bootstrap 模板、nacos-common.yml 结构 | [modules/px-nacos-spring-boot-starter.md](modules/px-nacos-spring-boot-starter.md) |
| `px-banner-spring-boot-starter` | 启动横幅，打印应用名 / Swagger 地址 | [modules/px-banner-spring-boot-starter.md](modules/px-banner-spring-boot-starter.md) |

---

## 本地校验

修改 Skill 后，在仓库根目录运行：

```powershell
pwsh -File ./validate-skill.ps1
```

校验器不依赖 Maven/npm，检查 Markdown 链接、组件索引、重复 YAML 根键、Spring Boot 3 API 口径、接口对象边界、危险示例和弱凭据默认值。输出的每个问题都包含文件与行号。

---

## 设计原则

- **规范先于产能**：宁可花 30 秒查组件对照表，也不要让 AI 凭记忆生成框架用法。
- **三层按需加载**：入口（`SKILL.md`）只做索引；`specs/` 6 份分卷按任务场景加载；`modules/` 14 份组件按命中场景加载。任意一层被跳过都容易踩坑。
- **规范随 px-framework 版本演进**：本仓库的版本号应当与所消费的 `px-framework` 主版本保持关联，避免过期配置误导 AI。
- **证据优先**：每个"组件使用关键提醒"都来自真实踩坑案例，不是拍脑袋约定。

---

## 贡献指南

新增 / 修改 skill 或 module 时：

1. **入口导航改动**（`SKILL.md`）—— 仅当调整**规范分卷索引**或**组件使用索引**时修改。不要把具体规则堆回入口文件，入口只做索引。
2. **规范分卷改动**（`specs/*.md`）—— 每份分卷对应一个任务场景，保持 6 份结构不随意增改；分卷内部新增条目时归入已有小节，并在末尾检查清单同步补充。
3. **组件文档改动**（`modules/px-*.md`）—— 一个组件一个文件，文件名与 artifactId 一致。文档结构建议：**模块职责 → 引入依赖 → 核心类 / API → 配置项 → 典型用法示例 → 关键提醒 / 踩坑**。
4. **新增组件** —— 先在 `SKILL.md` **组件对照表**加一行（需求场景 / artifactId / 关键能力 / 详细文档链接），再在 `modules/` 下新建 `.md`；如有关键踩坑点，同步加入 SKILL.md 的**组件使用关键提醒**列表。
5. **事实核对** —— 修改类名、方法签名、默认值、配置前缀或包路径前，对照当前 px-framework 主线源码；组件事实只在对应 `modules/` 文件维护。
6. **本地校验** —— 执行 `pwsh -File ./validate-skill.ps1`，所有检查通过后再提交 PR。
7. **提交 PR** —— 标题写清改动的入口 / 分卷 / 组件，描述里说明“是否会影响已存在业务代码”。
