unit Blog.Service;

interface

uses
  System.SysUtils,
  System.Classes,
  System.DateUtils,
  System.StrUtils,
  System.NetEncoding,
  mormot.core.base,
  mormot.core.data,
  mormot.core.json,
  mormot.core.interfaces,
  mormot.orm.core,
  mormot.rest.core,
  mormot.rest.server,
  mormot.core.text,
  mormot.core.os,
  mormot.crypt.core,
  mormot.core.unicode,
  mormot.core.datetime,  // 添加这个单元以使用 DateTimeToIso8601
  Blog.Model,
  Blog.JWT;

type
  /// <summary>博客服务接口</summary>
  IBlogService = interface(IInvokable)
    ['{B8F5E3D2-1A4C-4B8E-9D6F-3C2A5B7D8E9F}']

    /// <summary>用户登录</summary>
    function Login(const Username, Password, CaptchaID, CaptchaCode: RawUTF8): RawJSON;
    function GetLoginCaptcha: RawJSON;

    /// <summary>验证JWT令牌</summary>
    function VerifyToken(const Token: RawUTF8): RawJSON;

    /// <summary>获取文章列表</summary>
    function GetPosts(const PublishedOnly: Boolean = True): RawJSON;

    /// <summary>获取单篇文章</summary>
    function GetPost(ID: TID): RawJSON;

    /// <summary>创建文章</summary>
    function CreatePost(const Token, Title, Content, Summary, Author: RawUTF8;
      Published: Boolean): RawJSON;

    /// <summary>更新文章</summary>
    function UpdatePost(const Token: RawUTF8; ID: TID;
      const Title, Content, Summary, Author: RawUTF8; Published: Boolean): RawJSON;

    /// <summary>删除文章</summary>
    function DeletePost(const Token: RawUTF8; ID: TID): RawJSON;

    /// <summary>获取文章评论</summary>
    function GetComments(PostID: TID): RawJSON;

    /// <summary>创建评论</summary>
    function CreateComment(PostID: TID; const AuthorName, AuthorEmail, Content: RawUTF8): RawJSON;

    /// <summary>批准评论</summary>
    function ApproveComment(const Token: RawUTF8; ID: TID): RawJSON;

    /// <summary>删除评论</summary>
    function DeleteComment(const Token: RawUTF8; ID: TID): RawJSON;

    /// <summary>刷新令牌</summary>
    function RefreshToken(const Token: RawUTF8): RawJSON;

    /// <summary>修改当前用户密码</summary>
    function ChangePassword(const Token, OldPassword, NewPassword: RawUTF8): RawJSON;

    /// <summary>上传文章图片（保存到 www/uploads，返回可访问 URL）</summary>
    function UploadImage(const Token, FileName, MimeType, ImageData: RawUTF8): RawJSON;
  end;

  /// <summary>博客服务实现</summary>
  TBlogService = class(TInterfacedObject, IBlogService)
  private
    fServer: TRestServer;
    fJWT: TBlogJWT;
    fCaptchaStore: TStringList;
    function GetUserID(const Username: RawUTF8): TID;
    function GetUser(const Username: RawUTF8): TUser;
    function VerifyUserToken(const Token: RawUTF8; out UserID: TID;
      out Username: RawUTF8): Boolean;
    function SuccessResponse(const Data: RawJSON = 'null'): RawJSON;
    function ErrorResponse(const ErrorMsg: RawUTF8): RawJSON;
  public
    constructor Create(Server: TRestServer);
    destructor Destroy; override;

    function Login(const Username, Password, CaptchaID, CaptchaCode: RawUTF8): RawJSON;
    function GetLoginCaptcha: RawJSON;
    function VerifyToken(const Token: RawUTF8): RawJSON;
    function GetPosts(const PublishedOnly: Boolean): RawJSON;
    function GetPost(ID: TID): RawJSON;
    function CreatePost(const Token, Title, Content, Summary, Author: RawUTF8;
      Published: Boolean): RawJSON;
    function UpdatePost(const Token: RawUTF8; ID: TID;
      const Title, Content, Summary, Author: RawUTF8; Published: Boolean): RawJSON;
    function DeletePost(const Token: RawUTF8; ID: TID): RawJSON;
    function GetComments(PostID: TID): RawJSON;
    function CreateComment(PostID: TID; const AuthorName, AuthorEmail, Content: RawUTF8): RawJSON;
    function ApproveComment(const Token: RawUTF8; ID: TID): RawJSON;
    function DeleteComment(const Token: RawUTF8; ID: TID): RawJSON;
    function RefreshToken(const Token: RawUTF8): RawJSON;
    function ChangePassword(const Token, OldPassword, NewPassword: RawUTF8): RawJSON;
    function UploadImage(const Token, FileName, MimeType, ImageData: RawUTF8): RawJSON;
    procedure CleanupExpiredCaptcha;
    function CreateCaptchaID: RawUTF8;
    function CreateCaptchaCode: RawUTF8;
    function VerifyCaptcha(const CaptchaID, CaptchaCode: RawUTF8): Boolean;

  end;

  function HashPassword(const Password: RawUtf8): RawUtf8;

implementation

{ TBlogService }

function HashPassword(const Password: RawUtf8): RawUtf8;
begin
  Result := Sha256('BlogServerSalt_' + Password);
end;

constructor TBlogService.Create(Server: TRestServer);
begin
  inherited Create;
  Randomize;
  fServer := Server;
  fJWT := TBlogJWT.Create('D260D22C-0E20-4B2F-8DE1-87BCEA08D316');
  fCaptchaStore := TStringList.Create;
  fCaptchaStore.CaseSensitive := False;
  fCaptchaStore.NameValueSeparator := '=';
end;

destructor TBlogService.Destroy;
begin
  fCaptchaStore.Free;
  fJWT.Free;
  inherited;
end;

procedure TBlogService.CleanupExpiredCaptcha;
var
  i: Integer;
  P: Integer;
  ExpiresAt, NowUnix: Int64;
  V: string;
begin
  NowUnix := DateTimeToUnix(NowUTC);
  for i := fCaptchaStore.Count - 1 downto 0 do
  begin
    V := fCaptchaStore.ValueFromIndex[i];
    P := LastDelimiter('|', V);
    if P > 0 then
    begin
      ExpiresAt := StrToInt64Def(Copy(V, P + 1, MaxInt), 0);
      if (ExpiresAt = 0) or (ExpiresAt <= NowUnix) then
        fCaptchaStore.Delete(i);
    end
    else
      fCaptchaStore.Delete(i);
  end;
end;

function TBlogService.CreateCaptchaID: RawUTF8;
begin
  Result := FormatUTF8('%-%-%',
    [IntToHex(Cardinal(GetTickCount64), 8),
     IntToHex(Cardinal(Random(MaxInt)), 8),
     IntToHex(Cardinal(Random(MaxInt)), 8)]);
end;

function TBlogService.CreateCaptchaCode: RawUTF8;
const
  CHARS: RawUTF8 = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
var
  i: Integer;
begin
  SetLength(Result, 5);
  for i := 1 to 4 do
    Result[i] := CHARS[1 + Random(Length(CHARS))];
  Result[5] := CHARS[1 + Random(Length(CHARS))];
end;

function TBlogService.VerifyCaptcha(const CaptchaID, CaptchaCode: RawUTF8): Boolean;
var
  Key, V, StoredCode: string;
  P: Integer;
  ExpiresAt: Int64;
begin
  Result := False;
  if (CaptchaID = '') or (CaptchaCode = '') then
    Exit;

  CleanupExpiredCaptcha;
  Key := Utf8ToString(CaptchaID);
  V := fCaptchaStore.Values[Key];
  if V = '' then
    Exit;

  P := LastDelimiter('|', V);
  if P <= 1 then
    Exit;

  StoredCode := Copy(V, 1, P - 1);
  ExpiresAt := StrToInt64Def(Copy(V, P + 1, MaxInt), 0);
  if (ExpiresAt = 0) or (ExpiresAt <= DateTimeToUnix(NowUTC)) then
  begin
    fCaptchaStore.Values[Key] := '';
    Exit;
  end;

  Result := SameText(StoredCode, Utf8ToString(CaptchaCode));
  fCaptchaStore.Values[Key] := '';
end;

function TBlogService.GetUserID(const Username: RawUTF8): TID;
begin
  Result := fServer.Orm.OneFieldValueInt64(TUser, 'ID',
    FormatUTF8('Username=?', [], [Username]));
end;

function TBlogService.GetUser(const Username: RawUTF8): TUser;
var
  UserID: TID;
begin
  Result := nil;
  UserID := GetUserID(Username);
  if UserID > 0 then
  begin
    Result := TUser.Create;
    if not fServer.Orm.Retrieve(UserID, Result) then
      FreeAndNil(Result);
  end;
end;

function TBlogService.VerifyUserToken(const Token: RawUTF8; out UserID: TID;
  out Username: RawUTF8): Boolean;
begin
  Result := fJWT.VerifyToken(Token, UserID, Username);
end;

function TBlogService.SuccessResponse(const Data: RawJSON): RawJSON;
begin
  Result := FormatUTF8('{"success":true,"data":%}', [Data]);
end;

function TBlogService.ErrorResponse(const ErrorMsg: RawUTF8): RawJSON;
begin
  Result := FormatUTF8('{"success":false,"error":%}', [QuotedStrJson(ErrorMsg)]);
end;

function TBlogService.GetLoginCaptcha: RawJSON;
var
  CaptchaID, CaptchaCode: RawUTF8;
  Svg, Data, Ch, Noise: RawUTF8;
  i, X, Y, Rot, Gray: Integer;
  ExpiresAt: Int64;
begin
  CleanupExpiredCaptcha;
  CaptchaID := CreateCaptchaID;
  CaptchaCode := CreateCaptchaCode;
  ExpiresAt := DateTimeToUnix(NowUTC) + 300; // 5 minutes
  fCaptchaStore.Values[Utf8ToString(CaptchaID)] :=
    Utf8ToString(CaptchaCode) + '|' + IntToStr(ExpiresAt);

  // build a harder captcha: rotated chars + noise lines/dots
  Noise := '';
  for i := 0 to 5 do
  begin
    Noise := Noise + FormatUTF8(
      '<line x1="%" y1="%" x2="%" y2="%" stroke="#%02x%02x%02x" stroke-width="1"/>',
      [Random(160), Random(50), Random(160), Random(50),
       120 + Random(100), 120 + Random(100), 120 + Random(100)]);
  end;
  for i := 0 to 30 do
  begin
    Gray := 130 + Random(90);
    Noise := Noise + FormatUTF8(
      '<circle cx="%" cy="%" r="1" fill="#%02x%02x%02x"/>',
      [Random(160), Random(50), Gray, Gray, Gray]);
  end;

  Ch := '';
  X := 15;
  for i := 1 to Length(CaptchaCode) do
  begin
    Y := 25 + Random(10);
    Rot := -25 + Random(50);
    Gray := 20 + Random(80);
    Ch := Ch + FormatUTF8(
      '<text x="%" y="%" font-size="24" font-family="monospace" ' +
      'transform="rotate(%,%,%)" fill="#%02x%02x%02x">%</text>',
      [X, Y, Rot, X, Y, Gray, Gray, Gray, CaptchaCode[i]]);
    Inc(X, 25);
  end;

  Svg := '<svg xmlns="http://www.w3.org/2000/svg" width="160" height="50">' +
         '<rect width="160" height="50" fill="#f3f4f6"/>' +
         Noise + Ch + '</svg>';

  Data := FormatUTF8('{"captcha_id":%,"captcha_svg":%}',
    [QuotedStrJson(CaptchaID), QuotedStrJson(Svg)]);
  Result := SuccessResponse(Data);
end;

function TBlogService.Login(const Username, Password, CaptchaID,
  CaptchaCode: RawUTF8): RawJSON;
var
  User: TUser;
begin
  // 验证参数
  if (Username = '') or (Password = '') then
    Exit(ErrorResponse('Username and password are required'));
  if (CaptchaID = '') or (CaptchaCode = '') then
    Exit(ErrorResponse('Captcha is required'));
  if not VerifyCaptcha(CaptchaID, CaptchaCode) then
    Exit(ErrorResponse('Invalid captcha'));

  User := GetUser(Username);
  if not Assigned(User) then
    Exit(ErrorResponse('User not found'));

  try
    // 验证密码
    if User.Password = HashPassword(Password) then
    begin
      // 生成JWT令牌
      var Token := fJWT.GenerateToken(User);
      var Data := FormatUTF8('{"token":%,"user_id":%,"username":%,"expires_in":3600}',
        [QuotedStrJson(Token), User.ID, QuotedStrJson(User.Username)]);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Invalid password');
    end;
  finally
    User.Free;
  end;
end;

function TBlogService.VerifyToken(const Token: RawUTF8): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
begin
  if Token = '' then
    Exit(ErrorResponse('Token is required'));

  var Valid := fJWT.VerifyToken(Token, UserID, Username);
  if Valid then
  begin
    var Data := FormatUTF8('{"valid":true,"user_id":%,"username":%}',
      [UserID, QuotedStrJson(Username)]);
    Result := SuccessResponse(Data);
  end
  else
  begin
    var Data := '{"valid":false}';
    Result := SuccessResponse(Data);
  end;
end;

function TBlogService.RefreshToken(const Token: RawUTF8): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  User: TUser;
begin
  if Token = '' then
    Exit(ErrorResponse('Token is required'));

  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  User := GetUser(Username);
  if not Assigned(User) then
    Exit(ErrorResponse('User not found'));

  try
    // 生成新令牌
    var NewToken := fJWT.GenerateToken(User);
    var Data := FormatUTF8('{"token":%,"user_id":%,"username":%,"expires_in":3600}',
      [QuotedStrJson(NewToken), User.ID, QuotedStrJson(User.Username)]);
    Result := SuccessResponse(Data);
  finally
    User.Free;
  end;
end;

function TBlogService.GetPosts(const PublishedOnly: Boolean): RawJSON;
begin
  var JsonData: RawJSON;
  if PublishedOnly then
    JsonData := fServer.Orm.RetrieveListJson(TBlogPost, 'Published=1')
  else
    JsonData := fServer.Orm.RetrieveListJson(TBlogPost, '');

  Result := SuccessResponse(JsonData);
end;

function TBlogService.GetPost(ID: TID): RawJSON;
var
  Post: TBlogPost;
begin
  if ID = 0 then
    Exit(ErrorResponse('Invalid post ID'));

  Post := TBlogPost.Create;
  try
    if fServer.Orm.Retrieve(ID, Post) then
    begin
      var Data := ObjectToJson(Post);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Post not found');
    end;
  finally
    Post.Free;
  end;
end;

function TBlogService.CreatePost(const Token, Title, Content, Summary, Author: RawUTF8;
  Published: Boolean): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  Post: TBlogPost;
begin
  // 验证参数
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if Title = '' then
    Exit(ErrorResponse('Title is required'));
  if Content = '' then
    Exit(ErrorResponse('Content is required'));

  // 验证令牌
  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  Post := TBlogPost.Create;
  try
    Post.Title := Title;
    Post.Content := Content;
    Post.Summary := Summary;
    Post.Author := Author;
    Post.Published := Published;
    Post.CreatedAt := NowUTC;
    Post.UpdatedAt := Post.CreatedAt;

    var PostID := fServer.Orm.Add(Post, True);
    if PostID > 0 then
    begin
      // 使用 DateTimeToIso8601 转换时间
      var CreatedAtStr := DateTimeToIso8601(Post.CreatedAt, true, 'T', false);
      var Data := FormatUTF8('{"id":%,"title":%,"author":%,"published":%,"created_at":%}',
        [PostID,
         QuotedStrJson(Title),
         QuotedStrJson(Author),
         BoolToStr(Published, True),
         QuotedStrJson(CreatedAtStr)]);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Failed to create post');
    end;
  finally
    Post.Free;
  end;
end;

function TBlogService.UpdatePost(const Token: RawUTF8; ID: TID;
  const Title, Content, Summary, Author: RawUTF8; Published: Boolean): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  Post: TBlogPost;
begin
  // 验证参数
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if ID = 0 then
    Exit(ErrorResponse('Invalid post ID'));
  if Title = '' then
    Exit(ErrorResponse('Title is required'));
  if Content = '' then
    Exit(ErrorResponse('Content is required'));

  // 验证令牌
  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  Post := TBlogPost.Create;
  try
    if not fServer.Orm.Retrieve(ID, Post) then
      Exit(ErrorResponse('Post not found'));

    Post.Title := Title;
    Post.Content := Content;
    Post.Summary := Summary;
    Post.Author := Author;
    Post.Published := Published;
    Post.UpdatedAt := NowUTC;

    var Updated := fServer.Orm.Update(Post);
    if Updated then
    begin
      var Data := FormatUTF8('{"id":%,"title":%,"updated":true}',
        [ID, QuotedStrJson(Title)]);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Failed to update post');
    end;
  finally
    Post.Free;
  end;
end;

function TBlogService.DeletePost(const Token: RawUTF8; ID: TID): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  Post: TBlogPost;
  Html, UploadDir, FileName, AbsPath: string;
  Urls: TStringList;
  P, StartPos, EndPos: Integer;
begin
  // 验证参数
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if ID = 0 then
    Exit(ErrorResponse('Invalid post ID'));

  // 验证令牌
  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  // Try to cleanup uploaded files referenced by this post content.
  Post := TBlogPost.Create;
  Urls := TStringList.Create;
  try
    if fServer.Orm.Retrieve(ID, Post) then
    begin
      Html := Utf8ToString(Post.Content);
      P := 1;
      while True do
      begin
        StartPos := PosEx('/root/uploads/', Html, P);
        if StartPos <= 0 then
          Break;
        EndPos := StartPos;
        while (EndPos <= Length(Html)) and
              not (Html[EndPos] in ['"', '''', '<', '>', ' ', ')']) do
          Inc(EndPos);
        Urls.Add(Copy(Html, StartPos, EndPos - StartPos));
        P := EndPos + 1;
      end;

      UploadDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) + 'www\uploads\';
      for P := 0 to Urls.Count - 1 do
      begin
        FileName := ExtractFileName(StringReplace(Urls[P], '\', '/', [rfReplaceAll]));
        if FileName <> '' then
        begin
          AbsPath := UploadDir + FileName;
          if FileExists(AbsPath) then
            DeleteFile(AbsPath);
        end;
      end;
    end;
  finally
    Urls.Free;
    Post.Free;
  end;

  var Deleted := fServer.Orm.Delete(TBlogPost, ID);
  if Deleted then
  begin
    var Data := FormatUTF8('{"id":%,"deleted":true}', [ID]);
    Result := SuccessResponse(Data);
  end
  else
  begin
    Result := ErrorResponse('Failed to delete post');
  end;
end;

function TBlogService.GetComments(PostID: TID): RawJSON;
begin
  if PostID = 0 then
    Exit(ErrorResponse('Invalid post ID'));

  var JsonData := fServer.Orm.RetrieveListJson(TComment,
    FormatUTF8('PostID=? AND Approved=1', [PostID]));

  Result := SuccessResponse(JsonData);
end;

function TBlogService.CreateComment(PostID: TID; const AuthorName, AuthorEmail, Content: RawUTF8): RawJSON;
var
  Comment: TComment;
begin
  // 验证参数
  if PostID = 0 then
    Exit(ErrorResponse('Invalid post ID'));
  if AuthorName = '' then
    Exit(ErrorResponse('Author name is required'));
  if Content = '' then
    Exit(ErrorResponse('Content is required'));

  Comment := TComment.Create;
  try
    Comment.PostID := PostID;
    Comment.AuthorName := AuthorName;
    Comment.AuthorEmail := AuthorEmail;
    Comment.Content := Content;
    Comment.CreatedAt := NowUTC;
    Comment.Approved := True;

    var CommentID := fServer.Orm.Add(Comment, True);
    if CommentID > 0 then
    begin
      var CreatedAtStr := DateTimeToIso8601(Comment.CreatedAt, true, 'T', false);
      var Data := FormatUTF8('{"id":%,"author":%,"content":%,"created_at":%}',
        [CommentID,
         QuotedStrJson(AuthorName),
         QuotedStrJson(Copy(Content, 1, 100)), // 截取前100个字符
         QuotedStrJson(CreatedAtStr)]);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Failed to create comment');
    end;
  finally
    Comment.Free;
  end;
end;

function TBlogService.ApproveComment(const Token: RawUTF8; ID: TID): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  Comment: TComment;
begin
  // 验证参数
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if ID = 0 then
    Exit(ErrorResponse('Invalid comment ID'));

  // 验证令牌
  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  Comment := TComment.Create;
  try
    if not fServer.Orm.Retrieve(ID, Comment) then
      Exit(ErrorResponse('Comment not found'));

    Comment.Approved := True;
    var Updated := fServer.Orm.Update(Comment);
    if Updated then
    begin
      var Data := FormatUTF8('{"id":%,"approved":true}', [ID]);
      Result := SuccessResponse(Data);
    end
    else
    begin
      Result := ErrorResponse('Failed to approve comment');
    end;
  finally
    Comment.Free;
  end;
end;

function TBlogService.DeleteComment(const Token: RawUTF8; ID: TID): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
begin
  // 验证参数
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if ID = 0 then
    Exit(ErrorResponse('Invalid comment ID'));

  // 验证令牌
  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  var Deleted := fServer.Orm.Delete(TComment, ID);
  if Deleted then
  begin
    var Data := FormatUTF8('{"id":%,"deleted":true}', [ID]);
    Result := SuccessResponse(Data);
  end
  else
  begin
    Result := ErrorResponse('Failed to delete comment');
  end;
end;

function TBlogService.ChangePassword(const Token, OldPassword,
  NewPassword: RawUTF8): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  User: TUser;
begin
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if OldPassword = '' then
    Exit(ErrorResponse('Old password is required'));
  if NewPassword = '' then
    Exit(ErrorResponse('New password is required'));
  if Length(NewPassword) < 6 then
    Exit(ErrorResponse('New password must be at least 6 characters'));

  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  User := TUser.Create;
  try
    if not fServer.Orm.Retrieve(UserID, User) then
      Exit(ErrorResponse('User not found'));

    if User.Password <> HashPassword(OldPassword) then
      Exit(ErrorResponse('Old password is incorrect'));

    User.Password := HashPassword(NewPassword);
    if fServer.Orm.Update(User) then
      Result := SuccessResponse('{"changed":true}')
    else
      Result := ErrorResponse('Failed to change password');
  finally
    User.Free;
  end;
end;

function TBlogService.UploadImage(const Token, FileName, MimeType,
  ImageData: RawUTF8): RawJSON;
var
  UserID: TID;
  Username: RawUTF8;
  Decoded: TBytes;
  UploadDir, Ext, SavedName, SavedPath: string;
  FS: TFileStream;
  Url, Data: RawUTF8;
  Img: TPostImage;
begin
  if Token = '' then
    Exit(ErrorResponse('Token is required'));
  if ImageData = '' then
    Exit(ErrorResponse('Image data is required'));

  if not VerifyUserToken(Token, UserID, Username) then
    Exit(ErrorResponse('Invalid or expired token'));

  try
    Decoded := TNetEncoding.Base64.DecodeStringToBytes(Utf8ToString(ImageData));
  except
    on Exception do
      Exit(ErrorResponse('Invalid base64 image data'));
  end;

  if Length(Decoded) = 0 then
    Exit(ErrorResponse('Empty image data'));
  if Length(Decoded) > 10 * 1024 * 1024 then
    Exit(ErrorResponse('Image too large (max 10MB)'));

  Ext := LowerCase(ExtractFileExt(Utf8ToString(FileName)));
  if Ext = '' then
  begin
    if SameText(Utf8ToString(MimeType), 'image/png') then
      Ext := '.png'
    else if SameText(Utf8ToString(MimeType), 'image/jpeg') then
      Ext := '.jpg'
    else if SameText(Utf8ToString(MimeType), 'image/webp') then
      Ext := '.webp'
    else if SameText(Utf8ToString(MimeType), 'image/gif') then
      Ext := '.gif'
    else
      Ext := '.png';
  end;

  if not ((Ext = '.png') or (Ext = '.jpg') or (Ext = '.jpeg') or
          (Ext = '.webp') or (Ext = '.gif')) then
    Exit(ErrorResponse('Unsupported image type'));

  UploadDir := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0))) +
    'www\uploads\';
  if not DirectoryExists(UploadDir) then
    ForceDirectories(UploadDir);

  SavedName := FormatDateTime('yyyymmddhhnnsszzz', Now) + '_' +
    IntToStr(Random(1000000)) + Ext;
  SavedPath := UploadDir + SavedName;

  try
    FS := TFileStream.Create(SavedPath, fmCreate);
    try
      FS.WriteBuffer(Decoded[0], Length(Decoded));
    finally
      FS.Free;
    end;
  except
    on Exception do
      Exit(ErrorResponse('Failed to save image'));
  end;

  Url := '/root/uploads/' + StringToUtf8(SavedName);

  Img := TPostImage.Create;
  try
    Img.PostID := 0;
    Img.FileName := FileName;
    Img.StoragePath := Url;
    Img.MimeType := MimeType;
    Img.FileSize := Length(Decoded);
    Img.UploadedBy := UserID;
    Img.CreatedAt := NowUTC;
    fServer.Orm.Add(Img, True);
  finally
    Img.Free;
  end;

  Data := FormatUTF8('{"url":%,"file_name":%,"size":%}',
    [QuotedStrJson(Url), QuotedStrJson(FileName), Length(Decoded)]);
  Result := SuccessResponse(Data);
end;

initialization
  TInterfaceFactory.RegisterInterfaces([TypeInfo(IBlogService)]);

end.
