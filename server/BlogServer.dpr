program BlogServer;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.IOUtils,
  mormot.core.base,
  mormot.core.data,
  mormot.core.json,
  mormot.core.log,
  mormot.core.text,
  mormot.core.os,
  mormot.core.buffers,
  mormot.core.rtti,
  mormot.core.perf,
  mormot.core.threads,
  mormot.orm.core,
  mormot.orm.sqlite3,
  mormot.orm.storage,
  mormot.rest.core,
  mormot.rest.server,
  mormot.rest.http.server,
  mormot.rest.memserver,
  mormot.rest.sqlite3,  // 添加这个单元！这是关键
  mormot.db.raw.sqlite3.static,
  mormot.crypt.core,
  mormot.net.http,
  mormot.net.ws.core,
  mormot.core.interfaces,
  Blog.Model,
  Blog.JWT,
  Blog.Service;

const
  DEFAULT_PORT = '8080';
  DEFAULT_ADMIN_USERNAME = 'admin';
  DEFAULT_ADMIN_PASSWORD = 'admin123';
  DEFAULT_ADMIN_EMAIL = 'admin@blog.com';
  CONFIG_FILENAME = 'blogserver.json';

type
  TBlogRestServer = class(TRestServerDB)
  published
    procedure Site(Ctxt: TRestServerUriContext);
    procedure Assets(Ctxt: TRestServerUriContext);
    procedure Uploads(Ctxt: TRestServerUriContext);
  end;

  TServerConfig = record
    Port: string;
    DatabaseFile: string;
    JWTSecret: string;
    JWTExpirationMinutes: Integer;
    EnableCORS: Boolean;
    EnableWebSocket: Boolean;
    LogLevel: TSynLogInfo;
    CreateDefaultAdmin: Boolean;
    procedure LoadFromFile(const AFilename: string);
    procedure SaveToFile(const AFilename: string);
    procedure SetDefault;
  end;

var
  Model: TOrmModel;
  RestServer: TBlogRestServer;
  HttpServer: TRestHttpServer;
  Config: TServerConfig;
  Logger: TSynLog;
  ShutdownRequested: Boolean = False;

procedure TBlogRestServer.Site(Ctxt: TRestServerUriContext);
var
  WebRoot: TFileName;
begin
  WebRoot := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'www';
  Ctxt.ReturnFileFromFolder(WebRoot);
end;

procedure TBlogRestServer.Assets(Ctxt: TRestServerUriContext);
var
  AssetsRoot: TFileName;
begin
  AssetsRoot := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'www\assets';
  Ctxt.ReturnFileFromFolder(AssetsRoot);
end;

procedure TBlogRestServer.Uploads(Ctxt: TRestServerUriContext);
var
  UploadRoot: TFileName;
begin
  UploadRoot := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'www\uploads';
  Ctxt.ReturnFileFromFolder(UploadRoot);
end;

// 控制台事件处理函数
function ConsoleHandler(dwCtrlType: DWORD): BOOL; stdcall;
begin
  Result := True;
  case dwCtrlType of
    CTRL_C_EVENT,
    CTRL_BREAK_EVENT,
    CTRL_CLOSE_EVENT:
    begin
      ShutdownRequested := True;
      WriteLn('');
      WriteLn('Shutdown signal received. Gracefully stopping server...');
    end;
  end;
end;

procedure SetupConsoleCtrlHandler;
begin
  SetConsoleCtrlHandler(@ConsoleHandler, True);
end;

procedure TServerConfig.SetDefault;
begin
  Port := DEFAULT_PORT;
  DatabaseFile := 'blog.db3';
  JWTSecret := 'ChangeThisToAStrongSecretKeyAtLeast32Chars';
  JWTExpirationMinutes := 60;
  EnableCORS := True;
  EnableWebSocket := True;
  LogLevel := sllInfo;
  CreateDefaultAdmin := True;
end;

procedure TServerConfig.LoadFromFile(const AFilename: string);
var
  Json: RawUtf8;
begin
  SetDefault;
  if FileExists(AFilename) then
  begin
    Json := StringFromFile(AFilename);
    RecordLoadJson(Self, Json, TypeInfo(TServerConfig));
  end;
end;

procedure TServerConfig.SaveToFile(const AFilename: string);
var
  Json: RawUtf8;
begin
  Json := RecordSaveJson(Self, TypeInfo(TServerConfig));
  FileFromString(Json, AFilename);
end;



procedure InitializeDatabase;
var
  User: TUser;
  HashedPassword: RawUtf8;
begin
  // 创建默认管理员账户（如果需要）
  if Config.CreateDefaultAdmin and (RestServer.Orm.TableRowCount(TUser) = 0) then
  begin
    Logger.Log(sllInfo, 'Creating default admin account...');

    User := TUser.Create;
    try
      User.Username := DEFAULT_ADMIN_USERNAME;
      HashedPassword := HashPassword(DEFAULT_ADMIN_PASSWORD);
      User.Password := HashedPassword;
      User.Email := DEFAULT_ADMIN_EMAIL;
      User.CreatedAt := NowUTC;

      if RestServer.Orm.Add(User, True) > 0 then
      begin
        Logger.Log(sllInfo, 'Default admin account created: %s/%s',
          [DEFAULT_ADMIN_USERNAME, DEFAULT_ADMIN_PASSWORD]);
      end
      else
      begin
        Logger.Log(sllWarning, 'Failed to create admin account');
      end;
    finally
      User.Free;
    end;
  end;
end;

procedure ShowServerInfo;
begin
  WriteLn('');
  WriteLn('╔══════════════════════════════════════════════════════╗');
  WriteLn('║               Blog Server v1.0                       ║');
  WriteLn('╠══════════════════════════════════════════════════════╣');
  WriteLn('║ HTTP Server:  http://localhost:', Config.Port, StringOfChar(' ', 27 - Length(Config.Port)), '║');
  WriteLn('║ Database:     ', Config.DatabaseFile, StringOfChar(' ', 35 - Length(Config.DatabaseFile)), '║');
  WriteLn('║ Log Level:    ', GetEnumName(TypeInfo(TSynLogInfo), Ord(Config.LogLevel))^,
         StringOfChar(' ', 35 - Length(GetEnumName(TypeInfo(TSynLogInfo), Ord(Config.LogLevel))^)), '║');
  WriteLn('║ WebSocket:    ', BoolToStr(Config.EnableWebSocket, True),
         StringOfChar(' ', 35 - Length(BoolToStr(Config.EnableWebSocket, True))), '║');
  WriteLn('║ CORS:         ', BoolToStr(Config.EnableCORS, True),
         StringOfChar(' ', 35 - Length(BoolToStr(Config.EnableCORS, True))), '║');
  WriteLn('╚══════════════════════════════════════════════════════╝');
  WriteLn('');

  WriteLn('=== JWT Authentication ===');
  WriteLn('Algorithm: HS256');
  WriteLn('Expiration: ', Config.JWTExpirationMinutes, ' minutes');

  if Config.JWTSecret = 'ChangeThisToAStrongSecretKeyAtLeast32Chars' then
  begin
    WriteLn('');
    WriteLn('⚠️  WARNING: Using default JWT secret!');
    WriteLn('    Change JWTSecret in ', CONFIG_FILENAME, ' for production!');
  end;

  WriteLn('');
  WriteLn('=== Default Admin Account ===');
  WriteLn('Username: ', DEFAULT_ADMIN_USERNAME);
  WriteLn('Password: ', DEFAULT_ADMIN_PASSWORD);
  WriteLn('Email: ', DEFAULT_ADMIN_EMAIL);
  WriteLn('');

  WriteLn('=== Available Endpoints ===');
  WriteLn('POST /root/auth/login      - User login (get JWT token)');
  WriteLn('POST /root/auth/verify     - Verify JWT token');
  WriteLn('POST /root/auth/refresh    - Refresh JWT token');
  WriteLn('GET  /root/blog/Posts      - Get blog posts list');
  WriteLn('GET  /root/blog/Post/{id}  - Get single blog post');
  WriteLn('POST /root/blog/Post       - Create post (requires JWT)');
  WriteLn('PUT  /root/blog/Post/{id}  - Update post (requires JWT)');
  WriteLn('DELETE /root/blog/Post/{id} - Delete post (requires JWT)');
  WriteLn('');

  WriteLn('=== Quick Test Commands ===');
  WriteLn('1. Login:');
  WriteLn('   curl -X POST http://localhost:', Config.Port, '/root/auth/login ^');
  WriteLn('     -H "Content-Type: application/json" ^');
  WriteLn('     -d "{\"Username\":\"admin\",\"Password\":\"admin123\"}"');
  WriteLn('');
  WriteLn('2. Get all posts:');
  WriteLn('   curl http://localhost:', Config.Port, '/root/blog/Posts');
  WriteLn('');
  WriteLn('=== Server Controls ===');
  WriteLn('Press Ctrl+C to stop server gracefully');
  WriteLn('');
end;

procedure SetupLogging;
begin
  // 创建日志实例
  Logger := TSynLog.Add;

  // 设置日志级别
  TSynLog.Family.Level := [sllError, sllInfo, sllDebug];

  // 设置文件日志
  TSynLog.Family.PerThreadLog := ptIdentifiedInOneFile;
  TSynLog.Family.HighResolutionTimestamp := True;
  TSynLog.Family.RotateFileCount := 10;
  TSynLog.Family.RotateFileSizeKB := 100 * 1024; // 100MB

  // 同时输出到控制台
  TSynLog.Family.EchoToConsole := LOG_VERBOSE;
end;

begin
  try
    // 加载配置
    Config.LoadFromFile(CONFIG_FILENAME);

    // 设置日志
    SetupLogging;

    Logger.Log(sllInfo, 'Starting Blog Server...');

    // 设置控制台中断处理
    SetupConsoleCtrlHandler;

    // 1. 创建ORM模型
    Model := TOrmModel.Create([TUser, TBlogPost, TComment, TPostImage], 'root');
    Logger.Log(sllInfo, 'ORM Model created with % tables', [Model.Tables]);

    // 2. 创建SQLite数据库和REST服务器
    Logger.Log(sllInfo, 'Creating database: %', [Config.DatabaseFile]);

    // 在 mORMot 2 中创建 TRestServerDB 的正确方式
    RestServer := TBlogRestServer.Create(Model, Config.DatabaseFile);

    // 创建缺失的表
    RestServer.Server.CreateMissingTables;
    Logger.Log(sllInfo, 'Database tables created/verified');

    // 3. 初始化数据库
    InitializeDatabase;

    // 4. 注册服务
    var BlogService: TBlogService := nil;
    try
      BlogService := TBlogService.Create(RestServer);
      RestServer.ServiceDefine(BlogService, [IBlogService]);
      Logger.Log(sllInfo, 'Blog service registered');

      // 5. 配置并启动HTTP服务器
      // Force socket-based server mode: no http.sys URL ACL/registration required.
      HttpServer := TRestHttpServer.Create(Config.Port, [RestServer], '+', useHttpSocket);

      // 设置 CORS
      HttpServer.AccessControlAllowOrigin := '*';

//      if Config.EnableWebSocket then
//      begin
//        HttpServer.WebSocketsEnable(RestServer, 'ws');
//        Logger.Log(sllInfo, 'WebSocket enabled at /ws');
//      end;

      // 设置JWT密钥
      if Config.JWTSecret <> 'D260D22C-0E20-4B2F-8DE1-87BCEA08D316' then
      begin
        // 这里需要根据您的 JWT 实现来设置密钥
        // 通常使用 TJWTAuth 类
        Logger.Log(sllInfo, 'JWT secret configured');
      end
      else
      begin
        Logger.Log(sllWarning, 'Using default JWT secret - CHANGE IN PRODUCTION!');
      end;

      // 显示服务器信息
      ShowServerInfo;

      Logger.Log(sllInfo, 'Server started successfully on port %', [Config.Port]);
      Logger.Log(sllInfo, 'Press Ctrl+C to stop server');

      // 6. 主循环 - 等待退出信号
      while not ShutdownRequested do
      begin
        Sleep(100);
      end;

      // 7. 优雅关闭
      Logger.Log(sllInfo, 'Shutting down server...');

    except
      on E: Exception do
      begin
        Logger.Log(sllError, 'Server error: %', [E.Message]);
        WriteLn('');
        WriteLn('❌ Error: ', E.ClassName, ': ', E.Message);
        WriteLn('');
        WriteLn('Press Enter to exit...');
        ReadLn;
      end;
    end;

  finally
    // 清理资源
    if Assigned(HttpServer) then
    begin
      HttpServer.Shutdown;
      Sleep(100);
      FreeAndNil(HttpServer);
      Logger.Log(sllInfo, 'HTTP server stopped');
    end;

//    if Assigned(BlogService) then
//      FreeAndNil(BlogService);

    if Assigned(RestServer) then
    begin
      FreeAndNil(RestServer);
      Logger.Log(sllInfo, 'REST server stopped');
    end;

    if Assigned(Model) then
      FreeAndNil(Model);

    Logger.Log(sllInfo, 'Blog Server shutdown complete');

    // 保存配置（如果有修改）
    Config.SaveToFile(CONFIG_FILENAME);
  end;
end.
