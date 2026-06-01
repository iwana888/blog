unit Blog.JWT;

interface

uses
  mormot.core.base,
  mormot.core.data,
  mormot.core.json,
  mormot.core.rtti,
  mormot.crypt.core,
  mormot.crypt.jwt,
  mormot.core.text,
  mormot.core.os,
  Blog.Model;

type
  /// <summary>JWT管理类</summary>
  TBlogJWT = class
  private
    fJWT: TJwtHS256;
    fSecret: RawUTF8;
  public
    /// <summary>使用密钥初始化JWT</summary>
    constructor Create(const aSecret: RawUTF8);
    /// <summary>销毁JWT实例</summary>
    destructor Destroy; override;

    /// <summary>为用户生成JWT令牌</summary>
    function GenerateToken(User: TUser): RawUTF8;
    /// <summary>验证JWT令牌</summary>
    function VerifyToken(const Token: RawUTF8; out UserID: TID;
      out Username: RawUTF8): Boolean;
    /// <summary>验证JWT令牌并返回完整信息</summary>
    function VerifyTokenEx(const Token: RawUTF8; out JwtContent: TJwtContent): Boolean;

    /// <summary>获取JWT实例</summary>
    property JWT: TJwtHS256 read fJWT;
    /// <summary>获取JWT密钥</summary>
    property Secret: RawUTF8 read fSecret;
  end;

implementation

{ TBlogJWT }

constructor TBlogJWT.Create(const aSecret: RawUTF8);
begin
  inherited Create;
  fSecret := aSecret;

  // 创建JWT实例
  // 使用HS256算法，支持所有标准声明
  fJWT := TJwtHS256.Create(
    aSecret,                       // 密钥
    0,                             // PBKDF2轮数（0表示直接使用密钥）
    [jrcIssuer, jrcSubject, jrcAudience, jrcExpirationTime, jrcIssuedAt, jrcJwtID], // 声明
    ['blog-server'],               // 受众
    60,                            // 过期时间（分钟）
    0,                             // ID标识符
    '',                            // ID混淆密钥
    0);                            // 新的KDF轮数

  // 设置选项
  fJWT.Options := [joAllowUnexpectedClaims, joAllowUnexpectedAudience];
  // 允许自定义声明
end;

destructor TBlogJWT.Destroy;
begin
  fJWT.Free;
  inherited;
end;

function TBlogJWT.GenerateToken(User: TUser): RawUTF8;
var
  UserIDStr: RawUTF8;
begin
  // 将用户ID转换为字符串
  UserIDStr := Int64ToUtf8(User.ID);

  // 生成JWT令牌
  Result := fJWT.Compute(
    // 自定义声明
    ['user_id', UserIDStr,
     'username', User.Username,
     'email', User.Email,
     'role', 'user'],  // 默认角色

    // 标准声明
    'blog-server',      // 颁发者
    UserIDStr,         // 主题（用户ID）
    'blog-server',     // 受众
    0,                 // NotBefore
    0);                // ExpirationMinutes（使用默认值）
end;

function TBlogJWT.VerifyToken(const Token: RawUTF8; out UserID: TID;
  out Username: RawUTF8): Boolean;
var
  JwtContent: TJwtContent;
  UserIDStr: RawUTF8;
begin
  Result := False;
  UserID := 0;
  Username := '';

  // 验证令牌
  fJWT.Verify(Token, JwtContent);

  if JwtContent.result = jwtValid then
  begin
    // 从自定义声明中获取用户信息
    if JwtContent.data.GetAsRawUTF8('user_id', UserIDStr) and
       JwtContent.data.GetAsRawUTF8('username', Username) then
    begin
      // 转换用户ID
      UserID := Utf8ToInt64(UserIDStr);
      Result := True;
    end;
  end;
end;

function TBlogJWT.VerifyTokenEx(const Token: RawUTF8; out JwtContent: TJwtContent): Boolean;
begin
  // 验证令牌并返回完整内容
  fJWT.Verify(Token, JwtContent);
  Result := JwtContent.result = jwtValid;
end;

end.
