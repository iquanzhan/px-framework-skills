---
description: px-framework 公共框架开发规范手册。包含项目结构、命名与代码、接口层、数据层、配置基础设施、团队协作六大规范，以及各 px-* 组件使用索引。适用于所有基于 px-framework 的 Java 微服务工程。
---

# px-framework 开发规范

> **适用范围**：所有基于 px-framework 公共框架开发的 Java 微服务工程。
> **使用方式**：本文包含整体约定规范与组件使用索引。涉及具体组件实现细节时，按[组件使用索引](#七组件使用索引)加载 `modules/` 下对应文档。
> **深度参考**：`modules/` 目录下 15 个组件详细文档（完整配置项、API、高级用法）。

## 目录

1. [项目结构规范](#一项目结构规范)
2. [命名与代码规范](#二命名与代码规范)
3. [接口层规范](#三接口层规范)
4. [数据层规范](#四数据层规范)
5. [配置与基础设施规范](#五配置与基础设施规范)
6. [团队协作规范](#六团队协作规范)
7. [组件使用索引](#七组件使用索引)

---

## 一、项目结构规范

### 1.1 强制规则

- 父子 Maven 工程结构：父工程 + 业务模块 + api lib 模块（跨服务调用时）
- 子工程 pom.xml 引入的 jar **一律不写 `<version>`**，由父工程 `dependencyManagement`（px-dependencies BOM）统一管理版本号
- 新增 jar 前先查询父工程 `<dependencies>` 和 `<dependencyManagement>` 是否已引入；若未管理则先到根工程 `properties` 加版本号再加 `dependencyManagement`
- `spring.application.name` **全局唯一**（决定 Nacos 注册名、配置文件加载名、Redis Key 前缀）
- 启动类 **无需**手动添加 `@EnableDiscoveryClient` 和 `@EnableFeignClients`：前者由 Spring Cloud 自动激活；后者已在 `OpenFeignAutoConfiguration` 中声明（默认扫描 `com.zdpx.*.*.*.api` 包）

### 1.2 包名规范

- **父工程**：`groupId` 为 `com.zdpx.project.{project}`，`artifactId` 为 `{project}-parent`，`version` 从 `1.0.0` 起
- **微服务主包**：`com.zdpx.project.{module}`，启动类放在该包下（`{Module}Application.java`）
- **内部包结构**：`controller` / `service` / `mapper` / `entity` / `vo` 均在主包下建子包

### 1.3 模块目录结构

```text
{module}/
├── pdm/                         PowerDesigner 数据库建模文件（纳入 git 版本管理）
└── src/main/java/com/zdpx/project/{module}/
    ├── {Module}Application.java
    ├── api/            XxxControllerApi.java  （只写 Swagger 注解）
    ├── controller/     XxxController.java     （只写路由 + 业务委托）
    ├── service/        XxxService.java + impl/XxxServiceImpl.java
    ├── mapper/         XxxMapper.java
    ├── entity/         XxxEntity.java         （继承 BaseEntity）
    └── vo/
        ├── XxxQuery.java                       （继承 BaseSearch）
        ├── XxxVo.java
        └── codemsg/XxxCodeMsg.java
```

### 1.4 父工程 pom.xml 模板

```xml
<groupId>com.zdpx.project.{project}</groupId>
<artifactId>{project}-parent</artifactId>
<version>1.0.0</version>
<packaging>pom</packaging>

<properties>
    <pxframework.version>1.0.0</pxframework.version>
    <java.version>17</java.version>
</properties>

<dependencyManagement>
    <dependencies>
        <!-- 引入 px-framework BOM，统一管理所有组件版本，子模块无需写版本号 -->
        <dependency>
            <groupId>com.zdpx.pxframework</groupId>
            <artifactId>px-dependencies</artifactId>
            <version>${pxframework.version}</version>
            <type>pom</type>
            <scope>import</scope>
        </dependency>
    </dependencies>
</dependencyManagement>

<dependencies>
    <!-- bootstrap 启动器（必须引入，使 bootstrap.yml 生效） -->
    <dependency>
        <groupId>org.springframework.cloud</groupId>
        <artifactId>spring-cloud-starter-bootstrap</artifactId>
    </dependency>
</dependencies>
```

项目根目录同级还需添加：

**`lombok.config`**：

```text
config.stopBubbling = true
lombok.accessors.chain=true
lombok.tostring.callsuper=CALL
lombok.equalsandhashcode.callsuper=CALL
```

**`.gitignore`** 标准内容：

```text
*.class
*.log
*.ctxt
*.jar
*.war
*.nar
*.ear
*.zip
*.tar.gz
*.rar
.mtj.tmp/
hs_err_pid*
target/
.idea
*.iml
/upload
qr.png
/docker/docker-compose.yml
```

### 1.5 业务模块 pom.xml 依赖清单

```xml
<!-- 核心（每个模块必须引入） -->
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-database-spring-boot-starter</artifactId></dependency>
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-security-spring-boot-starter</artifactId></dependency>
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-nacos-spring-boot-starter</artifactId></dependency>
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-fastjson-spring-boot-starter</artifactId></dependency>
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-swagger-spring-boot-starter</artifactId></dependency>
<dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-log-spring-boot-starter</artifactId></dependency>

<!-- 启动横幅（可选，自动打印启动成功日志与 Swagger 链接） -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-banner-spring-boot-starter</artifactId></dependency> -->

<!-- 按需引入（取消注释即可） -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-redis-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-openfeign-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-data-permission-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-job-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-websocket-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-seata-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-report-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-api-system</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-api-file</artifactId></dependency> -->

<!-- 监控（接入 Spring Boot Admin 时引入） -->
<!-- <dependency><groupId>de.codecentric</groupId><artifactId>spring-boot-admin-starter-client</artifactId></dependency> -->
<!-- <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-actuator</artifactId></dependency> -->
```

### 1.6 业务模块 pom.xml build 配置

每个**可独立部署**的模块（非 lib 模块）`<build>` 部分固定写法：

```xml
<properties>
    <!-- 指向本模块启动类全限定名，spring-boot-maven-plugin 打包时使用 -->
    <start-class>com.zdpx.project.{module}.{Module}Application</start-class>
</properties>

<build>
    <finalName>${project.artifactId}</finalName>
    <plugins>
        <!-- Spring Boot 打包插件（必须） -->
        <plugin>
            <groupId>org.springframework.boot</groupId>
            <artifactId>spring-boot-maven-plugin</artifactId>
            <configuration>
                <mainClass>${start-class}</mainClass>
                <jvmArguments>-Dfile.encoding=UTF-8</jvmArguments>
            </configuration>
            <executions>
                <execution>
                    <goals><goal>repackage</goal></goals>
                </execution>
            </executions>
        </plugin>

        <!-- 字节码加密插件（生产环境保护代码） -->
        <plugin>
            <groupId>com.zdpx.common</groupId>
            <artifactId>classfinal-maven-plugin</artifactId>
            <configuration>
                <password>${class-pwd}</password>
                <packages>com.zdpx</packages>
                <!-- 排除不需要加密的第三方框架包（Seata/Spring/Alibaba 序列化机制依赖原始字节码） -->
                <excludes>org.spring,io.seata,com.alibaba</excludes>
            </configuration>
            <executions>
                <execution>
                    <phase>package</phase>
                    <goals><goal>classFinal</goal></goals>
                </execution>
            </executions>
        </plugin>
    </plugins>
</build>
```

> **注意**：`classfinal-maven-plugin` 的 `excludes` 必须包含 `io.seata` 和 `com.alibaba`，否则运行时 Seata / FastJSON 会因字节码被加密而报错。纯库模块（无 `main` 方法）不需要这两个插件。

### 1.7 启动类规范

- **只需用 `@SpringBootApplication`**。Spring Cloud 自动启用服务注册，`OpenFeignAutoConfiguration` 已通过 `@EnableFeignClients(basePackages = "com.zdpx.*.*.*.api")` 全局激活，**业务模块无需重复声明**
- 需异步方法支持时才加 `@EnableAsync`
- 引入 `px-banner-spring-boot-starter` 后，**启动成功日志和 Swagger 链接会自动打印**，业务代码不需手写 `log.info` 输出启动信息

```java
@SpringBootApplication
public class {Module}Application {
    public static void main(String[] args) {
        SpringApplication.run({Module}Application.class, args);
    }
}
```

> 参考框架自带服务的实际启动类：`px-auth/AuthApplication` 仅 `@SpringBootApplication`；`px-modules/px-system/SystemApplication` 仅 `@SpringBootApplication` + `@EnableAsync`（实现内有历史法定的 `log.info` 打印，新建服务推荐依赖 `px-banner` 而非手写）。

### 1.8 api lib 模块结构（跨服务调用时）

涉及跨服务调用时，FeignClient 需封装到独立的 api lib 模块：

```text
{project}-api/
└── {project}-api-{module}/               // 各业务微服务对外暴露的 FeignClient
    └── src/main/java/com/zdpx/project/{module}/api/
        ├── api/       RemoteXxxService.java      // FeignClient
        ├── entity/    共享实体
        ├── enums/     共享枚举
        └── vo/
            ├── form/      表单提交对象
            └── vo/        返回视图对象
```

- api 模块 `artifactId` 命名：`{project}-api-{module}`，包名：`com.zdpx.project.{module}.api`
- FeignClient 类名命名规范：`Remote{Xxx}Service`
- FeignClient **必须放在** `com.zdpx.*.*.api.api` 包路径下（第一个 `*` 为项目名，第二个 `*` 为子模块名），启动类的 `@EnableFeignClients` 才能扫描到

### 1.9 项目结构检查清单

- [ ] 父工程 `groupId` 为 `com.zdpx.project.{project}`，`packaging` 为 `pom`
- [ ] 父工程引入 `px-dependencies` BOM 管理版本
- [ ] 微服务主包名为 `com.zdpx.project.{module}`
- [ ] 启动类只用 `@SpringBootApplication`，**未多余添加** `@EnableDiscoveryClient` / `@EnableFeignClients`（由框架自动配置）
- [ ] `<properties>` 中定义了 `<start-class>`，指向正确的启动类全限定名
- [ ] `build` 包含 `spring-boot-maven-plugin`（`repackage`）和 `classfinal-maven-plugin`
- [ ] `classfinal` 的 `excludes` 包含 `org.spring,io.seata,com.alibaba`
- [ ] 项目根目录含 `lombok.config` 和完整 `.gitignore`
- [ ] `src` 同级有 `pdm/` 文件夹管理 PowerDesigner 建模文件
- [ ] 子工程 pom 依赖未写 `<version>`

---

## 二、命名与代码规范

### 2.1 方法命名规范

| 层 | 操作 | 方法名 |
| --- | --- | --- |
| Controller | 分页查询 | `search` / `searchPage` |
| Controller | 列表查询 | `list` |
| Controller | 单条查询 | `detail` |
| Controller | 新增 | `add` |
| Controller | 修改 | `updateById` |
| Controller | 删除 | `deleteById` / `batchDelete` |
| Service | 分页查询 | `page` |
| Service | 列表查询 | `listByXxx` / `list` |
| Service | 单条查询 | `getOne` / `getByXxx` |
| Service | 新增 | `add` |
| Service | 修改 | `saveXxx` / `updateXxx` |
| Service | 删除 | `deleteById` / `removeById` |

### 2.2 对象命名规范

| 类型 | 定义 | 示例 |
| --- | --- | --- |
| `entity` | 映射数据库实体，字段与表完全对应 | `XxxEntity` |
| `bo` | 业务对象，跨层传递复合业务数据 | `XxxBO` |
| `query` | 查询入参，参数 ≥ 3 个时使用 | `XxxQuery` |
| `form` | 表单提交对象 | `XxxForm` |
| `vo` | 视图层返回对象 | `XxxVo` |

### 2.3 返回值规范

- **有数据**：`Result<XxxVo>` 或 `Result<PageResult<XxxVo>>`
- **无数据**：`Result<Boolean>` + `return Result.success(true);`
- **Service 层操作方法返回 `void`**，有错误 `throw new GlobalException(...)`，禁止 `return boolean`

### 2.4 异常处理规范

- 统一使用 `throw new GlobalException(XxxCodeMsg.XXX)` 抛出业务异常
- **不捕获 `GlobalException`**，由框架 `GlobalExceptionHandler` 统一处理
- **尽量少用 try-catch**：业务错误直接抛 `GlobalException`，仅在需要对第三方库异常进行转换包装时才使用
- 参数校验失败由 `GlobalExceptionHandler` 统一拦截，无需在接口内单独处理

### 2.5 事务规范

| 场景 | 注解 |
| --- | --- |
| 单服务多表操作 | `@Transactional(rollbackFor = Exception.class)` |
| 跨微服务原子操作 | `@GlobalTransactional(rollbackFor = Exception.class)` |
| 只读查询 | 不加事务 |

- **禁止在 Controller 上加 `@Transactional`**
- `@Transactional` 与 `@GlobalTransactional` 不可混用在同一方法上

### 2.6 数据查询规范

- **条件查询必须使用 `LambdaQueryWrapper`**，禁止字符串形式 `new QueryWrapper<>().eq("column", ...)`（无类型安全保障，重构时易出错）
- **跨 Service 调用时禁止在调用方传递 `Wrapper`**；调用方必须调用被调用 Service 自己封装的查询方法

```java
// ❌ 错误：跨 Service 传递 Wrapper
List<Dept> list = deptService.list(new LambdaQueryWrapper<Dept>().eq(Dept::getName, name));

// ✅ 正确：被调用 Service 封装查询方法
List<Dept> list = deptService.listByNameAndParentId(name, parentId);
```

### 2.7 对象转换规范（MapStruct）

减少使用 `BeanUtil.copyProperties()`（无类型安全保障），推荐用 MapStruct：

```java
@Mapper(componentModel = "spring")
public interface XxxConverter {
    // 方法命名规范：源对象2目标对象
    XxxVo entity2Vo(XxxEntity entity);
    List<XxxVo> entityList2VoList(List<XxxEntity> list);

    // 字段名不一致时用 @Mapping 映射
    @Mapping(source = "srcField", target = "dstField")
    XxxVo entityWithMap(XxxEntity entity);
}

// 使用：像普通 Bean 一样注入
@Resource private XxxConverter xxxConverter;
XxxVo vo = xxxConverter.entity2Vo(entity);
```

### 2.8 配置读取规范

**禁止**在业务类中直接用 `@Value` 读取配置，**必须声明 `@ConfigurationProperties` 属性类**并设置合理默认值：

```java
@Data
@ConfigurationProperties(prefix = "px.xxx")
public class XxxProperties {
    private String host = "localhost";
    private Integer port = 8080;
}
```

### 2.9 枚举规范

**所有业务枚举必须实现 `BaseEnum<V>` 或 `BaseIntegerEnum`**（框架标准契约），不要各自造轮子定义 `getValue/getName`：

```java
import com.zdpx.pxframework.core.enums.BaseIntegerEnum;
import com.baomidou.mybatisplus.annotation.EnumValue;

public enum StatusEnum implements BaseIntegerEnum {

    NORMAL(0, "正常"),
    DISABLED(1, "禁用");

    @EnumValue                  // MyBatis Plus 持久化此字段
    private final Integer value;
    private final String name;

    StatusEnum(Integer value, String name) {
        this.value = value;
        this.name = name;
    }

    @Override public Integer getValue() { return value; }
    @Override public String  getName()  { return name; }
}
```

- 查找使用 `EnumUtil.ofValue(StatusEnum.class, 1)` 或 `EnumUtil.ofValueOrThrow(...)`
- 数据库字段类型用 `TINYINT` 或 `INT`，MyBatis Plus 自动与 `@EnumValue` 字段对应
- **禁止**在枚举内再写 `ofCode` / `fromInt` 这类查找方法，统一用 `EnumUtil`

### 2.10 框架工具类选型

下表为业务编码时**首选**的框架工具类，避免引入第三方等价库或重复造轮子。详细 API 见 `modules/px-common-core.md`。

| 场景 | 优先使用 | 替代等价（禁用） |
| --- | --- | --- |
| Bean/List 拷贝 | `PxBeanUtil.copyProperties` / `copyListProperties` | Spring `BeanUtils`、Apache `BeanUtils`（无类型安全） |
| 获取客户端 IP | `IpUtil.getIpAddr(request)` | 手写读取 `X-Forwarded-For` |
| 脱离上下文拿 Request/Response | `RequestUtil.getRequest()` / `getResponse()` | 手写 `RequestContextHolder` |
| File/Stream ↔ MultipartFile | `MultipartUtil.file2MultipartFile` / `inputStream2MultipartFile` | 自行 new `MockMultipartFile` |
| 脱离 DI 获取 Bean | `SpringContextHolderUtil.getBean(Xxx.class)` | 自行实现 `ApplicationContextAware` |
| 本地 JSON 文件导出 | `ExportFileUtil.createJsonFile` | 手写 `File` + `FileWriter`（临时目录硬编码 `./temp/`） |

> **对象转换优先级**：`MapStruct`（跨层转换） > `PxBeanUtil.copyProperties`（同结构快速拷贝） > 手写 getter/setter。

---

## 三、接口层规范

### 3.1 强制规则

1. **Controller / ControllerApi 分离**：Swagger 注解（`@Tag`/`@Operation`）全部写在 `ControllerApi` 接口，Controller 只写路由注解和业务委托
2. **操作接口必须加 `@RequiresPermissions`**（增删改/导入导出/敏感查询）
3. **`@OperateLog` 只加在 Controller 方法上**，普通查询接口不加（除需审计的敏感查询）
4. **`@Tag(name)` 与 `@OperateLog(module)` 语义一致**，不写 `module` 时自动读取 `@Tag(name)`
5. **无数据返回统一** `Result<Boolean>` + `return Result.success(true);`

### 3.2 RESTful 路径规范

- URL 只用**名词**，禁止出现动词（`/xxx-info` 而非 `/getXxx`）
- 路径中**禁止大写字母**，多词用**中划线**连接（`/base-info` 而非 `/baseInfo`）
- `@PathVariable`、`@RequestParam` **必须显式写 `value`**，如 `@PathVariable("id") String id`
- GET 用 query 参数（`?name=xx`）；POST/PUT 用 body JSON；DELETE/PUT 单参用 path

### 3.3 ControllerApi 接口模板

```java
@Tag(name = "xxx管理")
public interface XxxControllerApi {
    @Operation(summary = "分页查询xxx")
    Result<PageResult<XxxVo>> search(Long size, Long page, XxxQuery query);

    @Operation(summary = "xxx详情")
    Result<XxxVo> detail(@Parameter(description = "ID") String id);

    @Operation(summary = "新增xxx")
    Result<XxxEntity> add(XxxEntity entity);

    @Operation(summary = "修改xxx")
    Result<Boolean> updateById(String id, XxxEntity entity);

    @Operation(summary = "删除xxx")
    Result<Boolean> delete(String id);
}
```

### 3.4 Controller 实现模板

```java
@RestController
@RequestMapping("/xxx")
public class XxxController implements XxxControllerApi {

    @Resource
    private XxxService xxxService;

    @RequiresPermissions("xxx:view")
    @GetMapping("/{size}/{page}")
    @Override
    public Result<PageResult<XxxVo>> search(@PathVariable("size") Long size,
                                            @PathVariable("page") Long page,
                                            XxxQuery query) {
        if (page <= 0) page = 1L;
        if (size <= 0) size = 10L;
        Page<XxxEntity> p = new Page<>(page, size);
        xxxService.page(p, xxxService.buildWrapper(query));
        return Result.success(new PageResult<>(p.getTotal(), p.getSize(), p.getCurrent(), p.getRecords()));
    }

    @RequiresPermissions("xxx:add")
    @OperateLog(type = OperateTypeEnum.CREATE)
    @PostMapping
    @Override
    public Result<XxxEntity> add(@RequestBody @Validated(AddGroup.class) XxxEntity entity) {
        xxxService.add(entity);
        return Result.success(entity);
    }

    @RequiresPermissions("xxx:edit")
    @OperateLog(type = OperateTypeEnum.UPDATE)
    @PutMapping("/{id}")
    @Override
    public Result<Boolean> updateById(@PathVariable("id") String id,
                                      @RequestBody @Validated(UpdateGroup.class) XxxEntity entity) {
        entity.setId(id);
        xxxService.updateXxx(entity);
        return Result.success(true);
    }

    @RequiresPermissions("xxx:delete")
    @OperateLog(type = OperateTypeEnum.DELETE)
    @DeleteMapping("/{id}")
    @Override
    public Result<Boolean> delete(@PathVariable("id") String id) {
        xxxService.delete(id);
        return Result.success(true);
    }

    // 导出：关闭响应体记录
    @OperateLog(type = OperateTypeEnum.EXPORT, logResultData = false)
    @PostMapping("/export")
    public void export(@RequestBody XxxQuery query, HttpServletResponse response) throws Exception {
        // 具体实现参见 modules/px-report-spring-boot-starter.md
    }
}
```

### 3.5 安全注解速查

| 注解 | 场景 | 示例 |
| --- | --- | --- |
| `@RequiresPermissions` | 权限码控制（推荐） | `@RequiresPermissions("xxx:add")` |
| `@RequiresRoles` | 角色控制 | `@RequiresRoles("admin")` |
| `@NotNeedLogin` | 全局需登录时开放此接口 | `@NotNeedLogin` |
| `@RequiresLogin` | 全局不需登录时保护此接口 | `@RequiresLogin` |
| `@InnerAuth` | 仅允许内部 Feign 调用 | `@InnerAuth` |

- 权限码格式：`{模块}:{资源}:{操作}` → `system:user:add`
- 多值 OR 逻辑：`@RequiresPermissions(value = {"a","b"}, logical = Logical.OR)`

### 3.6 内部接口（@InnerAuth）使用

```java
// 提供方
@InnerAuth
@GetMapping("/info/{id}")
public Result<XxxVo> getById(@PathVariable("id") String id,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source) { ... }

// 调用方 Feign 接口声明
@GetMapping("/xxx/info/{id}")
Result<XxxVo> getById(@PathVariable("id") String id,
        @RequestHeader(SecurityConstant.FROM_SOURCE) String source);

// 调用时传 INNER 常量
remoteXxxService.getById(id, SecurityConstant.INNER);
```

### 3.7 获取登录用户

```java
// Controller 参数注入（推荐）
public Result<Boolean> op(@PathVariable("id") String id, LoginUser loginUser) { ... }

// Service / 非 Controller 层（基于 ThreadLocal）
String userId = SecurityContextHolder.getUserId();
LoginUser user = SecurityContextHolder.getUser();
```

### 3.8 参数校验规范

**校验分组定义**（置于 `vo/group/` 目录）：

```java
public interface AddGroup extends javax.validation.groups.Default {}
public interface UpdateGroup extends javax.validation.groups.Default {}
```

**Entity 字段加校验**：

```java
@NotBlank(message = "名称不能为空", groups = {AddGroup.class, UpdateGroup.class})
private String name;
```

- `groups = {AddGroup.class}` → 仅新增时校验
- `groups = {UpdateGroup.class}` → 仅修改时校验
- 不写 `groups` → 两种场景均生效

**Controller 启用校验**：

```java
@PostMapping
public Result<XxxEntity> add(@RequestBody @Validated(AddGroup.class) XxxEntity entity) { ... }

@PutMapping("/{id}")
public Result<Boolean> updateById(@PathVariable("id") String id,
                                  @RequestBody @Validated(UpdateGroup.class) XxxEntity entity) { ... }
```

**常用校验注解速查**（`jakarta.validation.constraints.*` + 框架自定义）：

| 注解 | 说明 |
| --- | --- |
| `@NotNull` | 不允许 null（对象、Integer 等） |
| `@NotBlank` | 字符串非 null 且长度 > 0（常用于 String） |
| `@NotEmpty` | 不允许 null 且不允许空（字符串/集合） |
| `@Size(min,max)` | 字符串/集合元素数在指定范围内 |
| `@Length(min,max)` | 字符串长度范围（Hibernate Validator） |
| `@Min(value)` / `@Max(value)` | 数值 ≥ / ≤ value |
| `@Range(min,max)` | 数值在 [min, max] 范围内 |
| `@DecimalMin` / `@DecimalMax` | 小数范围 |
| `@Pattern(regex)` | 正则匹配 |
| `@Email` | 邮箱格式 |
| `@Past` / `@Future` | 过去/未来日期 |
| `@AssertTrue` / `@AssertFalse` | Boolean 断言 |
| **`@Phone`**（框架） | 中国大陆手机号校验（11 位数字） |
| **`@ListValue(value={0,1,2})`**（框架） | Integer 值必须在指定数组内 |

框架自定义注解位于 `com.zdpx.pxframework.core.validator.annotation.*`，使用方式与 Jakarta 注解一致：

```java
import com.zdpx.pxframework.core.validator.annotation.Phone;
import com.zdpx.pxframework.core.validator.annotation.ListValue;

@Phone(message = "请输入正确的手机号")
private String mobile;

@ListValue(value = {0, 1}, message = "性别只能是 0(男) 或 1(女)")
private Integer gender;
```

**直接校验 List 入参**（`@RequestBody List<Long> ids` 原生无法 `@Valid`，使用 `ValidateList` 包装）：

```java
import com.zdpx.pxframework.core.validator.ValidateList;

// Controller
@PostMapping("/batch-delete")
public Result<Boolean> batchDelete(@RequestBody @Valid ValidateList<String> ids) {
    xxxService.batchDelete(ids);   // ValidateList<E> implements List<E>，直接当 List 用
    return Result.success(true);
}
```

`ValidateList` 内置 `@NotEmpty(message="请求的数据不能为空")`，空集合会自动触发校验失败。

### 3.9 接口层检查清单

- [ ] 操作接口是否加了 `@RequiresPermissions`
- [ ] 操作接口（增删改/导出/导入）是否加了 `@OperateLog`
- [ ] 无数据返回是否用 `Result<Boolean>` + `Result.success(true)`
- [ ] Swagger 注解是否全部在 `ControllerApi` 接口上，Controller 上无 `@Tag`/`@Operation`
- [ ] `@PathVariable`/`@RequestParam` 是否显式写了 `value`
- [ ] Service 中是否存在 `return Result.error(...)` 或 `return false` 的错误写法（应改为 throw）
- [ ] 导出接口是否设置 `logResultData = false`

---

## 四、数据层规范

### 4.1 强制规则

1. **所有 Entity 继承 `BaseEntity`**（含数据权限时继承 `BasePermissionEntity`），主键为 `String`（雪花 ID）
2. **每张表必须有 `delete_status TINYINT DEFAULT 0` 字段**（逻辑删除，MyBatis Plus 自动过滤）
3. **禁止手动赋值 `creator`/`createTime`**，框架自动填充
4. **Service 方法返回 `void`**，错误直接 `throw new GlobalException(...)`
5. 条件查询必须使用 `LambdaQueryWrapper`（见 [2.6](#26-数据查询规范)）
6. 跨 Service 调用禁止传递 `Wrapper`（见 [2.6](#26-数据查询规范)）

### 4.2 Entity 模板

```java
@Data
@EqualsAndHashCode(callSuper = false)
@Accessors(chain = true)
@TableName
public class XxxEntity extends BaseEntity {
    // 需要数据权限时改为：extends BasePermissionEntity

    @Schema(description = "名称")
    @NotBlank(message = "名称不能为空", groups = {AddGroup.class, UpdateGroup.class})
    private String name;

    @Schema(description = "状态（0正常 1禁用）")
    private Integer status;
}
```

### 4.3 查询参数模板（BaseSearch）

```java
@Data
@EqualsAndHashCode(callSuper = false)
public class XxxQuery extends BaseSearch {
    // BaseSearch 内置：startDate / endDate / sortBy（驼峰，自动转下划线）/ sort（asc|desc）
    private String name;
    private Integer status;
}
```

### 4.4 Mapper 接口模板

```java
@Mapper
public interface XxxMapper extends BaseMapper<XxxEntity> {
    // 简单 CRUD 由 MyBatis Plus 自动生成，无需手写
    // 复杂查询在此声明方法，SQL 写在 resources/mapper/XxxMapper.xml 中
}
```

### 4.5 Service 标准模板

```java
// 接口
public interface XxxService extends IService<XxxEntity> {
    void add(XxxEntity entity);
    void updateXxx(XxxEntity entity);
    void delete(String id);
    QueryWrapper<XxxEntity> buildWrapper(XxxQuery query);
}

// 实现
@Service
public class XxxServiceImpl extends ServiceImpl<XxxMapper, XxxEntity> implements XxxService {

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void add(XxxEntity entity) {
        long count = count(new LambdaQueryWrapper<XxxEntity>().eq(XxxEntity::getName, entity.getName()));
        if (count > 0) throw new GlobalException(XxxCodeMsg.XXX_NAME_EXIST.fillArgs(entity.getName()));
        save(entity);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void updateXxx(XxxEntity entity) {
        if (getById(entity.getId()) == null) throw new GlobalException(CodeMsg.UPDATE_NOT_EXIST);
        updateById(entity);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public void delete(String id) {
        if (getById(id) == null) throw new GlobalException(CodeMsg.UPDATE_NOT_EXIST);
        removeById(id);
    }

    @Override
    public QueryWrapper<XxxEntity> buildWrapper(XxxQuery query) {
        QueryWrapper<XxxEntity> wrapper = new QueryWrapper<>();
        BaseSearchHandler.fillSearchWrapper(query, wrapper);  // 填充时间范围 + 排序
        wrapper.lambda()
            .like(StringUtils.isNotBlank(query.getName()), XxxEntity::getName, query.getName())
            .eq(query.getStatus() != null, XxxEntity::getStatus, query.getStatus());
        return wrapper;
    }
}
```

### 4.6 达梦数据库建表规范

底层数据库采用**达梦数据库（DM）**，建表须遵守：

- **表名与字段名使用大写字母**（DM 默认大小写不敏感，团队统一大写）
- **表名用单数名词**（`USER_INFO` 而非 `USER_INFOS`）
- 布尔类型用 `IS_XXX TINYINT`（1=是，0=否），不使用 `BOOLEAN`/`BIT`
- 小数类型用 `DECIMAL`，**禁止 `FLOAT`/`DOUBLE`**（精度损失）
- 字符串用 `VARCHAR2`；长度超过 5000 时改用 `TEXT` 并单独建表
- **禁止物理外键**，采用逻辑外键（避免级联锁影响并发）
- **禁止存储过程**（难调试、无移植性）
- **必备字段**：`ID`、`CREATE_TIME`、`UPDATE_TIME`、`DELETE_STATUS`、`CREATOR`、`EDITOR`

### 4.7 错误码规范

- 错误码 = **来源字母前缀（1位）+ 五位数字编号**，共 6 位
- 来源前缀：`A`=用户侧异常，`B`=系统侧异常，`C`=第三方异常
- 框架通用段：`A00001-A00999` / `B00001-B00999`（已占用，勿重复）
- 各微服务自定义段：**微服务间步长间距 1000**，**同微服务各大类间距 100**
- 新服务编号段需在团队内申请，避免不同服务出现相同错误码

```java
// vo/codemsg/{Module}CodeMsg.java
public class {Module}CodeMsg extends CodeMsg {
    // 示例：本模块分配到 A01100 起 → 权限类 A01101-A01199，资源类 A01201-A01299
    public static final CodeMsg XXX_NOT_EXIST  = new CodeMsg("A01101", "xxx不存在");
    public static final CodeMsg XXX_NAME_EXIST = new CodeMsg("A01102", "xxx名称[%s]已存在");
    public static final CodeMsg XXX_IN_USE     = new CodeMsg("A01103", "xxx正在使用，无法删除");
}
```

### 4.8 数据层检查清单

- [ ] Entity 继承 `BaseEntity`，无多余的 `id`/`createTime` 等字段
- [ ] 每张表的 DDL 中有 `delete_status TINYINT NOT NULL DEFAULT 0`
- [ ] 建表时表名/字段名为大写单数名词，无物理外键、无存储过程
- [ ] Mapper 含 `@Mapper` 注解
- [ ] Service 操作方法加了 `@Transactional(rollbackFor = Exception.class)`
- [ ] 条件查询全部使用 `LambdaQueryWrapper`
- [ ] 跨 Service 查询没有传递 `Wrapper`，而是调用对方封装的查询方法
- [ ] 错误码编号段在项目内唯一，不与其他模块冲突
- [ ] 如需数据权限，Entity 继承 `BasePermissionEntity` 并在启动类注册规则

---

## 五、配置与基础设施规范

### 5.1 强制规则

- `bootstrap.yml` 只放 Nacos 连接配置，**业务配置（数据源/Redis/安全等）全部放 Nacos**
- Nacos 命名空间填写 **ID（UUID 格式）**，不是命名空间名称字符串
- **生产环境关闭 Swagger**：`px.swagger.enabled: false`
- 敏感配置通过环境变量注入：`${ENV_VAR:defaultValue}`

### 5.2 bootstrap.yml 多环境拆分

推荐三文件分离模式：

**`bootstrap.yml`**（公共，提交 git）：

```yaml
spring:
  application:
    name: {service-name}                    # 全局唯一
  profiles:
    active: dev                             # 部署时覆盖：--spring.profiles.active=test

px:
  nacos:
    ip: ${NACOS_HOST:192.168.x.x}
    port: 8848
    namespace: ${NACOS_NAMESPACE:dev}       # 命名空间 ID（非名称）
    username: ${NACOS_USERNAME:nacos}
    password: ${NACOS_PASSWORD:nacos}
    group: DEFAULT_GROUP
    cluster: DEFAULT
  swagger:
    base-package: com.zdpx.project.{module}.controller
    title: {模块} API 文档

spring:
  cloud:
    nacos:
      discovery:
        server-addr: ${px.nacos.ip}:${px.nacos.port}
        namespace: ${px.nacos.namespace}
        username: ${px.nacos.username}
        password: ${px.nacos.password}
        cluster-name: ${px.nacos.cluster}
      config:
        server-addr: ${px.nacos.ip}:${px.nacos.port}
        namespace: ${px.nacos.namespace}
        username: ${px.nacos.username}
        password: ${px.nacos.password}
        group: ${px.nacos.group}
        file-extension: yml
        shared-configs:
          - dataId: nacos-common.yml
            group: ${px.nacos.group}
            refresh: true
```

**`bootstrap-dev.yml`**（开发，提交 git，填写开发 Nacos 地址）：

```yaml
px:
  nacos:
    ip: 192.168.x.x
    port: 8848
    namespace: {dev-namespace-uuid}         # 命名空间 UUID
```

**`bootstrap-test.yml`**（测试/生产，不含敏感值，通过环境变量注入）：

```yaml
px:
  nacos:
    ip: ${NACOS_IP}
    port: ${NACOS_PORT:8848}
    namespace: ${NACOS_NAMESPACE}
```

### 5.3 Nacos 配置文件组织规则

```text
Nacos 配置中心（同一命名空间内）
├── nacos-common.yml          所有服务共享（Redis、安全公共配置、Swagger 公共）
├── {appName}.yml             服务专属（数据源、端口、业务开关）
└── {appName}-{profile}.yml   环境专属（可选，覆盖前两个）
```

### 5.4 `{appName}.yml` 典型内容

```yaml
server:
  port: 8xxx

px:
  database:
    data-source-config:
      url: jdbc:dm://127.0.0.1:5236/{DB_SCHEMA}
      username: ${DB_USERNAME:root}
      password: ${DB_PASSWORD:123456}
      driver-class-name: dm.jdbc.driver.DmDriver
    druid:
      user-name: admin                  # Druid 监控界面登录用户
      password: admin                   # Druid 监控界面登录密码
    global-config:
      enable-logic-delete: true         # 逻辑删除（默认字段 delete_status）
      enable-create-time: true          # 创建时间自动填充
      enable-update-time: true          # 更新时间自动填充
      enable-version: true              # 乐观锁版本号（字段 version）
  swagger:
    base-package: com.zdpx.project.{module}.controller
    title: {模块} API 文档
    enabled: true                       # 生产环境改为 false
    enabled-auth: true                  # 生产建议保持 true
  logging:
    operator-log:
      enabled: true                     # false = 关闭操作日志记录
    http-log:
      enabled: true                     # false = 关闭 API 请求日志输出
  open-feign:
    # 开发环境指定被调服务 IP，测试/生产置空走 Nacos 服务发现
    system-url: ""
    xxx-url: ""
```

> - Druid 监控界面：`http://ip:port/druid/`
> - Swagger 文档：`http://ip:port/doc.html`

### 5.5 基础设施检查清单

- [ ] `spring.application.name` 全局唯一
- [ ] `bootstrap.yml` 中无数据源/Redis 等业务配置
- [ ] Nacos namespace 填写的是 ID 而非名称字符串
- [ ] 生产环境 `px.swagger.enabled: false`
- [ ] 敏感配置通过环境变量注入（`${ENV_VAR:default}`）

---

## 六、团队协作规范

### 6.1 Git Commit 规范

提交时使用 IDEA **Git Commit Template** 插件，按类型填写提交信息：

| 类型 | 含义 |
| --- | --- |
| `feat` | 新增功能 |
| `fix` | 修复 Bug |
| `docs` | 文档/注释变更 |
| `style` | 代码格式（不影响逻辑） |
| `refactor` | 重构（既不修复 Bug 也不新增功能） |
| `perf` | 性能优化 |
| `test` | 测试相关 |
| `chore` | 依赖/脚手架配置变更 |
| `revert` | 撤销提交 |
| `ci` | 持续集成配置 |

- **小粒度提交**：完成一个完整小功能并自测通过后立即提交，禁止积攒大批代码一次性提交
- **禁止未经验证直接提交**
- 提交前勾选 IDEA 的 Reformat Code 选项，保持代码格式一致

### 6.2 代码注释规范（Java 文件头）

```java
/**
 * 类名称
 *
 * @Description: 类详细说明
 * @Author Cheng Xiaoxiao
 * @Date: 2025/10/28 16:17
 */
```

---

## 七、组件使用索引

遵守上述 1~6 章规范的前提下，遇到以下场景时，**按下表加载对应 `modules/` 文档获取详细配置项、完整 API 和高级用法**。

### 7.1 组件对照表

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
| WebSocket 实时推送 | `px-websocket-spring-boot-starter` | `WebSocketMessageSender`、`WebSocketMessageListener` | `modules/px-websocket-spring-boot-starter.md` |
| 定时任务 / 任务调度 | `px-job-spring-boot-starter` | `JobHandler`、`SchedulerManager` | `modules/px-job-spring-boot-starter.md` |
| 报表生成（Word / PDF） | `px-report-spring-boot-starter` | `WordUtil`、`WordPdfUtil`、FreeMarker 模板 | `modules/px-report-spring-boot-starter.md` |
| Nacos 注册与配置中心 | `px-nacos-spring-boot-starter` | bootstrap 模板、nacos-common.yml 结构 | `modules/px-nacos-spring-boot-starter.md` |
| 框架核心类 | `px-common-core`（内嵌） | `Result`/`PageResult`/`CodeMsg`/`GlobalException`/`BaseEntity` | `modules/px-common-core.md` |
| 启动横幅（可选） | `px-banner-spring-boot-starter` | 启动成功后自动打印应用名/Swagger 地址 | `modules/px-banner-spring-boot-starter.md` |
| 文件上传 / 下载 | `px-api-file` | `RemoteUploadService`、`FileDownloadUtil` | — |
| 系统服务 Feign 封装 | `px-api-system` | 用户 / 部门 / 角色等远程调用接口 | — |
| 服务健康监控 | `spring-boot-admin-starter-client` + `spring-boot-starter-actuator` | 接入 Spring Boot Admin | — |

### 7.2 组件使用通用流程

1. **识别需求** → 在 [7.1](#71-组件对照表) 找到对应组件
2. **取消 pom.xml 注释** 引入依赖（见 [1.5](#15-业务模块-pomxml-依赖清单)）
3. **查阅 `modules/` 详细文档** 获取完整配置项、API、示例代码和高级用法
4. **遵守本文 1~6 章规范** 实施，不要违反项目结构/命名/异常处理等约定
5. **在 Nacos 中补充必要的业务配置**（数据源、Redis、Seata 等）

### 7.3 组件使用关键提醒

以下是使用各组件时 **最常踩坑、必须首先知道的核心规则**（详细用法查 `modules/`）：

- **px-redis**：Key 规则 `{模块}:{资源}:{id}`，框架自动加 `zdpx:{appName}:` 前缀，**代码中不要手动加前缀**；分布式锁一律用 `executeWithLock` 自动释放，**禁用**手动 `tryLock/unlock`。
- **px-openfeign**：组件已全局 `@EnableFeignClients(basePackages = "com.zdpx.*.*.*.api")`，**业务模块启动类无需重复声明**；FeignClient **必须在 `com.zdpx.*.*.api.api` 包下**；`contextId` 全局唯一；异步线程中调用需手动传递 `SecurityContextHolder` 并在 `finally` 中 `remove()`。
- **px-seata**：**仅跨微服务**原子操作才用 `@GlobalTransactional`；参与服务**全部**需引入依赖且数据库需建 `undo_log` 表；与 `@Transactional` 不可混用在同一方法。
- **px-security**：权限码格式 `{模块}:{资源}:{操作}`；非 Nacos 模式需在配置文件显式配置 `px.open-feign.auth-url` 和 `px.open-feign.system-url`。
- **px-log**：`@OperateLog` **只**加在 Controller 方法上；导出/下载接口设置 `logResultData = false`；普通查询接口不加。
- **px-report**：Linux 下 Word 转 PDF 中文乱码需部署目录同级加 `font/` 目录放置字体文件，或设置环境变量 `FONT_PATH`。
- **px-data-permission**：Entity 需继承 `BasePermissionEntity`（含 `deptId`，INSERT 时自动填充），并在启动类注册 `DeptDataPermissionRuleCustomizer` Bean；管理员全量操作用 `@DataPermission(enable = false)` 关闭过滤。
- **px-websocket**：`WebSocketMessageListener#getType()` 全局唯一；监听方法内**不能**调用 `SecurityContextHolder`（非 HTTP 线程），改用 `WebSocketFrameworkUtil.getLoginUser(session)`。
- **px-job**：`JobHandler` Bean 名称全局唯一；多实例场景在 `execute()` 内用分布式锁防重（`waitTime=0` 获取失败直接 return）。

---

> **提示**：本文为规范决策手册。**不要在本文件中查找组件的完整 API 或所有配置项**——那些内容统一在 `modules/` 下对应文档中，按 [7.1](#71-组件对照表) 索引读取。
