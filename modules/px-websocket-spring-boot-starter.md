# px-websocket-spring-boot-starter 开发者指南

> **适用基线**：px-framework `1.1.0-spring-boot3`。
> **职责**：提供 WebSocket 端点、握手用户绑定、会话管理、按消息类型分发和本地消息发送。

## 一、引入依赖

```xml
<dependency>
    <groupId>com.zdpx.pxframework</groupId>
    <artifactId>px-websocket-spring-boot-starter</artifactId>
</dependency>
```

版本由 `px-dependencies` BOM 管理。组件依赖当前安全与 JSON 能力，业务模块不要重复注册 `WebSocketConfigurer` 覆盖框架端点。

## 二、配置

```yaml
px:
  websocket:
    path: /ws
```

`px.websocket.path` 默认 `/ws`。`WebSocketAutoConfiguration` 通过 `AutoConfiguration.imports` 装载，并注册默认 `WebSocketSessionManager` 与 `WebSocketMessageSender`；业务自定义同类型 Bean 时默认实现退让。

## 三、消息协议与监听器

客户端消息格式：

```json
{
  "type": "notice",
  "content": "{\"text\":\"hello\"}"
}
```

每种消息类型实现一个 Listener：

```java
@Component
public class NoticeMessageListener implements WebSocketMessageListener<NoticeMessage> {

    @Override
    public void onMessage(WebSocketSession session, NoticeMessage message) {
        LoginUser loginUser = WebSocketFrameworkUtil.getLoginUser(session);
        // 按业务权限处理消息
    }

    @Override
    public String getType() {
        return "notice";
    }
}
```

- `getType()` 在应用内必须唯一，框架据此路由消息。
- Listener 运行在线程化的 WebSocket 会话上下文，不依赖 `SecurityContextHolder`；登录用户从 `WebSocketFrameworkUtil.getLoginUser(session)` 获取。
- `content` 由 JSON 处理器按 Listener 泛型反序列化，消息对象保持明确结构，不传任意 Map 承载业务状态。

## 四、发送消息

```java
@Resource
private WebSocketMessageSender messageSender;

public void notifyUser(String userId, NoticeMessage message) {
    messageSender.sendUserObject(userId, "notice", message);
}
```

| 方法 | 作用 |
| --- | --- |
| `sendUser` / `sendUserObject` | 发给指定用户的全部在线 Session |
| `send` / `sendObject` | 发给全部在线 Session |
| `sendSession` / `sendSessionObject` | 发给指定 Session |

字符串方法的 `messageContent` 必须是 JSON；对象方法由 Fastjson2 序列化。

## 五、认证与会话边界

- 握手拦截器调用当前 `SecurityUtil.getToken()`，再通过 `AuthUtil.getLoginUser(token)` 获取用户并写入 Session attributes。
- 当前框架认证 Header 为 `Authentication`；组件没有显式实现 query 参数 token 解析，不要生成 `?token=` 连接示例。
- 未携带 token 时握手仍返回 true，Session 中登录用户可能为空；需要强登录的业务 Listener 必须显式校验用户并拒绝匿名消息。
- 默认 `LocalWebSocketMessageSender` 只管理本实例 Session。多实例部署若要求跨实例广播，需要自定义 `WebSocketMessageSender`，通过 Redis/MQ 路由到持有 Session 的节点。
- 自动配置当前允许所有 Origin patterns；生产项目应结合网关与部署域名评估并收紧来源，不把通配符视为安全默认。

## 六、检查清单

- [ ] `px.websocket.path` 与网关转发路径一致
- [ ] 每个 Listener 的 `getType()` 唯一
- [ ] Listener 从 Session 获取 `LoginUser`，并处理匿名用户
- [ ] 未使用 query token 作为当前组件认证方式
- [ ] 多实例推送已明确采用本地会话还是自定义分布式 Sender
- [ ] 消息对象、大小限制、异常处理和权限边界已定义