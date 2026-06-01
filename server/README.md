# Blog Server

基于 Delphi mORMot 2 的博客系统服务端。

## 技术栈

- **语言**: Delphi
- **框架**: mORMot 2
- **数据库**: SQLite
- **协议**: HTTP/REST

## 项目文件

- `BlogServer.dpr` - 主程序入口
- `BlogServer.dproj` - Delphi 项目文件
- `Blog.Model.pas` - 数据模型定义
- `Blog.Service.pas` - 业务逻辑服务

## 数据模型

### TUser (用户表)
```pascal
- ID: TID (主键)
- Username: RawUTF8 (用户名)
- Password: RawUTF8 (密码)
- Email: RawUTF8 (邮箱)
```

### TBlogPost (博客文章表)
```pascal
- ID: TID (主键)
- Title: RawUTF8 (标题)
- Content: RawUTF8 (内容)
- Summary: RawUTF8 (摘要)
- Author: RawUTF8 (作者)
- Published: Boolean (是否发布)
- CreatedAt: TDateTime (创建时间)
- UpdatedAt: TDateTime (更新时间)
```

### TComment (评论表)
```pascal
- ID: TID (主键)
- PostID: TID (文章ID)
- AuthorName: RawUTF8 (评论者昵称)
- AuthorEmail: RawUTF8 (评论者邮箱)
- Content: RawUTF8 (评论内容)
- CreatedAt: TDateTime (创建时间)
- Approved: Boolean (是否已审核)
```

## API 接口

### 认证接口
- `POST /api/IBlogService/Login` - 管理员登录
  - 参数: Username, Password
  - 返回: JWT Token

### 文章接口
- `POST /api/IBlogService/GetPosts` - 获取文章列表
  - 参数: PublishedOnly (Boolean, 默认true)
  - 返回: 文章列表 JSON

- `POST /api/IBlogService/GetPost` - 获取单篇文章
  - 参数: ID
  - 返回: 文章对象

- `POST /api/IBlogService/CreatePost` - 创建文章
  - 参数: Title, Content, Summary, Author, Published
  - 返回: 新文章ID

- `POST /api/IBlogService/UpdatePost` - 更新文章
  - 参数: ID, Title, Content, Summary, Author, Published
  - 返回: Boolean

- `POST /api/IBlogService/DeletePost` - 删除文章
  - 参数: ID
  - 返回: Boolean

### 评论接口
- `POST /api/IBlogService/GetComments` - 获取评论列表
  - 参数: PostID
  - 返回: 评论列表 JSON

- `POST /api/IBlogService/CreateComment` - 创建评论
  - 参数: PostID, AuthorName, AuthorEmail, Content
  - 返回: 新评论ID

- `POST /api/IBlogService/DeleteComment` - 删除评论
  - 参数: ID
  - 返回: Boolean

## 编译和运行

### 使用 Delphi IDE
1. 打开 `BlogServer.dproj`
2. 选择编译配置 (Debug/Release)
3. 按 F9 编译并运行

### 使用命令行
```bash
cd server
msbuild BlogServer.dproj /p:Configuration=Release
```

## 配置

### 服务器配置
- 默认端口: 8080
- 数据库文件: blog.db (自动创建)
- CORS: 已启用，允许所有来源

### 默认管理员账户
- 用户名: `admin`
- 密码: `admin123`

**注意**: 生产环境请修改默认密码！

## 依赖

需要安装 mORMot 2 框架。请从以下地址获取：
https://github.com/synopse/mORMot2

## 注意事项

1. **密码安全**: 当前示例中密码未加密，生产环境应使用 bcrypt 或其他加密算法
2. **JWT密钥**: 生产环境请使用安全的随机密钥
3. **数据库备份**: 定期备份 SQLite 数据库文件
4. **HTTPS**: 生产环境建议使用 HTTPS

## 故障排除

### 编译错误
- 确保已正确安装 mORMot 2 框架
- 检查库路径设置

### 运行时错误
- 检查端口 8080 是否被占用
- 确保有写入权限（用于创建数据库文件）

### 数据库错误
- 删除 `blog.db` 文件重新创建
- 检查磁盘空间

## 许可证

MIT License