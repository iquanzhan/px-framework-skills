# 项目结构规范

> **所属**：px-framework 开发规范分卷（对应原 `SKILL.md` 第一章）
> **加载时机**：新建 Maven 工程 / 调整 pom.xml 依赖 / 编写启动类 / 拆分 api lib 模块
> **相关分卷**：[命名与代码](./naming-and-code.md) · [接口层](./web-layer.md) · [数据层](./data-layer.md) · [配置基础设施](./infrastructure.md) · [团队协作](./team-collaboration.md)
> **组件详情**：引入的 `px-*-spring-boot-starter` 请查 `../modules/`

---

## 1.1 强制规则

- 父子 Maven 工程结构：父工程 + 业务模块 + api lib 模块（跨服务调用时）
- 当前开发基线为 px-framework `1.1.0-spring-boot3`、Java release 17、Spring Boot 3.4.4；更高版本 JDK 可运行构建，但默认不提高目标字节码版本
- 子工程 pom.xml 引入的 jar **一律不写 `<version>`**，由父工程 `dependencyManagement`（px-dependencies BOM）统一管理版本号
- 新增 jar 前先查询父工程 `<dependencies>` 和 `<dependencyManagement>` 是否已引入；若未管理则先到根工程 `properties` 加版本号再加 `dependencyManagement`
- `spring.application.name` **全局唯一**（决定 Nacos 注册名、配置文件加载名、Redis Key 前缀）
- 启动类 **无需**手动添加 `@EnableDiscoveryClient` 和 `@EnableFeignClients`：前者由 Spring Cloud 自动激活；后者已在 `OpenFeignAutoConfiguration` 中声明（默认扫描 `com.zdpx.*.*.*.api` 包）
- API 模块只承载跨服务契约；只有实际声明 `@FeignClient` 的 API 子模块引入 OpenFeign，API 父模块不兜底引入
- 公共 starter 只暴露自身职责依赖；自动配置类使用 `@AutoConfiguration` 并登记到 `META-INF/spring/org.springframework.boot.autoconfigure.AutoConfiguration.imports`
- starter 配置使用 `@ConfigurationProperties`，由 `@EnableConfigurationProperties` 或项目现有 Boot 3 注册方式纳入容器；测试使用 JUnit Jupiter

## 1.2 包名规范

- **父工程**：`groupId` 为 `com.zdpx.project.{project}`，`artifactId` 为 `{project}-parent`，`version` 从 `1.0.0` 起
- **微服务主包**：`com.zdpx.project.{module}`，启动类放在该包下（`{Module}Application.java`）
- **内部包结构**：`controller` / `service` / `mapper` / `entity` / `vo` 均在主包下建子包

## 1.3 模块目录结构

```text
{module}/
├── pdm/                         PowerDesigner 数据库建模文件（纳入 git 版本管理）
└── src/main/java/com/zdpx/project/{module}/
    ├── {Module}Application.java
    ├── api/            XxxControllerApi.java  （只写 Swagger 注解）
    ├── controller/     XxxController.java     （只写路由 + 业务委托）
    ├── converter/      XxxConverter.java
    ├── service/        XxxService.java + impl/XxxServiceImpl.java
    ├── mapper/         XxxMapper.java
    ├── entity/         XxxEntity.java         （继承 BaseEntity，仅用于持久化）
    └── vo/
        ├── form/XxxForm.java                  （新增/修改入参）
        ├── query/XxxQuery.java                （继承 BaseSearch）
        ├── vo/XxxVo.java                      （接口返回对象）
        └── codemsg/XxxCodeMsg.java
```

## 1.4 父工程 pom.xml 模板

```xml
<groupId>com.zdpx.project.{project}</groupId>
<artifactId>{project}-parent</artifactId>
<version>1.0.0</version>
<packaging>pom</packaging>

<properties>
    <pxframework.version>1.1.0-spring-boot3</pxframework.version>
    <java.version>17</java.version>
    <maven.compiler.release>17</maven.compiler.release>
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

## 1.5 业务模块 pom.xml 依赖清单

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
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-seata-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-report-spring-boot-starter</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-api-system</artifactId></dependency> -->
<!-- <dependency><groupId>com.zdpx.pxframework</groupId><artifactId>px-api-file</artifactId></dependency> -->

<!-- 监控（接入 Spring Boot Admin 时引入） -->
<!-- <dependency><groupId>de.codecentric</groupId><artifactId>spring-boot-admin-starter-client</artifactId></dependency> -->
<!-- <dependency><groupId>org.springframework.boot</groupId><artifactId>spring-boot-starter-actuator</artifactId></dependency> -->
```

## 1.6 业务模块 pom.xml build 配置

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

## 1.7 启动类规范

- 保留 `@SpringBootApplication` 作为基础入口；框架已提供服务发现与 Feign 扫描，业务模块不重复添加 `@EnableDiscoveryClient` / `@EnableFeignClients`
- 业务确有异步能力时可加 `@EnableAsync`；数据权限等扩展 Bean 使用独立配置类，保持启动类职责清晰
- 引入 `px-banner-spring-boot-starter` 后，启动成功日志和 Swagger 链接由框架打印，业务代码无需手写启动日志

```java
@SpringBootApplication
public class {Module}Application {
    public static void main(String[] args) {
        SpringApplication.run({Module}Application.class, args);
    }
}
```

> 参考框架自带服务的实际启动类：`px-auth/AuthApplication` 仅声明基础入口；`px-modules/px-system/SystemApplication` 按异步需求增加 `@EnableAsync`。新建服务优先依赖 `px-banner` 输出启动信息。

## 1.8 api lib 模块结构（跨服务调用时）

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

## 1.9 项目结构检查清单

- [ ] 父工程 `groupId` 为 `com.zdpx.project.{project}`，`packaging` 为 `pom`
- [ ] 父工程引入 `px-dependencies:1.1.0-spring-boot3` BOM 管理版本
- [ ] Java 编译 release 为 17；新增测试使用 JUnit Jupiter
- [ ] 微服务主包名为 `com.zdpx.project.{module}`
- [ ] 启动类未重复添加 `@EnableDiscoveryClient` / `@EnableFeignClients`；其他注解均有明确业务用途
- [ ] `<properties>` 中定义了 `<start-class>`，指向正确的启动类全限定名
- [ ] build 包含 `spring-boot-maven-plugin`（`repackage`）和 `classfinal-maven-plugin`
- [ ] `classfinal` 的 `excludes` 包含 `org.spring,io.seata,com.alibaba`
- [ ] 项目根目录含 `lombok.config` 和完整 `.gitignore`
- [ ] `src` 同级有 `pdm/` 文件夹管理 PowerDesigner 建模文件
- [ ] 子工程 pom 依赖未写 `<version>`
- [ ] API 父子模块依赖边界正确，公共 starter 未反向依赖业务模块
- [ ] 新增 starter 自动配置已登记到 `AutoConfiguration.imports`，配置属性已注册
