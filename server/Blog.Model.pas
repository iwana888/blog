unit Blog.Model;

interface

uses
  mormot.core.base,
  mormot.orm.core;

type
  /// <summary>用户模型</summary>
  TUser = class(TOrm)
  private
    fUsername: RawUTF8;
    fPassword: RawUTF8;
    fEmail: RawUTF8;
    fCreatedAt: TDateTime;
  published
    /// <summary>用户名</summary>
    property Username: RawUTF8 index 50 read fUsername write fUsername;
    /// <summary>密码哈希</summary>
    property Password: RawUTF8 index 64 read fPassword write fPassword;
    /// <summary>邮箱</summary>
    property Email: RawUTF8 index 100 read fEmail write fEmail;
    /// <summary>创建时间</summary>
    property CreatedAt: TDateTime read fCreatedAt write fCreatedAt;
  end;

  /// <summary>博客文章模型</summary>
  TBlogPost = class(TOrm)
  private
    fTitle: RawUTF8;
    fContent: RawUTF8;
    fSummary: RawUTF8;
    fAuthor: RawUTF8;
    fPublished: Boolean;
    fCreatedAt: TDateTime;
    fUpdatedAt: TDateTime;
  published
    /// <summary>文章标题</summary>
    property Title: RawUTF8 index 200 read fTitle write fTitle;
    /// <summary>文章内容</summary>
    property Content: RawUTF8 read fContent write fContent;
    /// <summary>文章摘要</summary>
    property Summary: RawUTF8 index 500 read fSummary write fSummary;
    /// <summary>作者</summary>
    property Author: RawUTF8 index 100 read fAuthor write fAuthor;
    /// <summary>是否发布</summary>
    property Published: Boolean read fPublished write fPublished;
    /// <summary>创建时间</summary>
    property CreatedAt: TDateTime read fCreatedAt write fCreatedAt;
    /// <summary>更新时间</summary>
    property UpdatedAt: TDateTime read fUpdatedAt write fUpdatedAt;
  end;

  /// <summary>评论模型</summary>
  TComment = class(TOrm)
  private
    fPostID: TID;
    fAuthorName: RawUTF8;
    fAuthorEmail: RawUTF8;
    fContent: RawUTF8;
    fCreatedAt: TDateTime;
    fApproved: Boolean;
  published
    /// <summary>关联的文章ID</summary>
    property PostID: TID read fPostID write fPostID;
    /// <summary>评论者姓名</summary>
    property AuthorName: RawUTF8 index 50 read fAuthorName write fAuthorName;
    /// <summary>评论者邮箱</summary>
    property AuthorEmail: RawUTF8 index 100 read fAuthorEmail write fAuthorEmail;
    /// <summary>评论内容</summary>
    property Content: RawUTF8 read fContent write fContent;
    /// <summary>创建时间</summary>
    property CreatedAt: TDateTime read fCreatedAt write fCreatedAt;
    /// <summary>是否批准</summary>
    property Approved: Boolean read fApproved write fApproved;
  end;

  /// <summary>文章图片元数据</summary>
  TPostImage = class(TOrm)
  private
    fPostID: TID;
    fFileName: RawUTF8;
    fStoragePath: RawUTF8;
    fMimeType: RawUTF8;
    fFileSize: Int64;
    fUploadedBy: TID;
    fCreatedAt: TDateTime;
  published
    /// <summary>关联文章ID，上传时可为0，发布后可回填</summary>
    property PostID: TID read fPostID write fPostID;
    /// <summary>原始文件名</summary>
    property FileName: RawUTF8 index 200 read fFileName write fFileName;
    /// <summary>可访问路径，如 /root/uploads/xxx.png</summary>
    property StoragePath: RawUTF8 index 500 read fStoragePath write fStoragePath;
    /// <summary>MIME 类型</summary>
    property MimeType: RawUTF8 index 80 read fMimeType write fMimeType;
    /// <summary>文件字节数</summary>
    property FileSize: Int64 read fFileSize write fFileSize;
    /// <summary>上传用户ID</summary>
    property UploadedBy: TID read fUploadedBy write fUploadedBy;
    /// <summary>上传时间</summary>
    property CreatedAt: TDateTime read fCreatedAt write fCreatedAt;
  end;

implementation

end.
