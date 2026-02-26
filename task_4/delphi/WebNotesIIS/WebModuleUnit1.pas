unit WebModuleUnit1;

interface

uses
  System.SysUtils,
  System.Classes,
  System.IniFiles,
  System.StrUtils,
  System.DateUtils,
  System.JSON,
  Data.DB,
  Web.HTTPApp,
  FireDAC.Stan.Intf,
  FireDAC.Stan.Option,
  FireDAC.Stan.Param,
  FireDAC.Stan.Error,
  FireDAC.DatS,
  FireDAC.Phys.Intf,
  FireDAC.DApt.Intf,
  FireDAC.Stan.Async,
  FireDAC.DApt,
  FireDAC.Comp.DataSet,
  FireDAC.Comp.Client,
  FireDAC.Phys,
  FireDAC.Phys.MSSQL,
  FireDAC.Phys.MSSQLDef;

type
  TWebModule1 = class(TWebModule)
    procedure WebModule1DispatchAction(Sender: TObject; Request: TWebRequest;
      Response: TWebResponse; var Handled: Boolean);
  private
    function AppFolder: string;
    function ConfigPath: string;
    function NewConnection: TFDConnection;
    function NoteToJson(const Q: TFDQuery): TJSONObject;
    function NotesToJsonArray(const Q: TFDQuery): TJSONArray;

    procedure SendJson(Response: TWebResponse; Obj: TJSONValue; StatusCode: Integer = 200);
    procedure SendText(Response: TWebResponse; const Text, ContentType: string; StatusCode: Integer = 200);
    procedure SendError(Response: TWebResponse; StatusCode: Integer; const MessageText: string);

    procedure HandleIndex(Response: TWebResponse);
    procedure HandleNotesCollection(Request: TWebRequest; Response: TWebResponse);
    procedure HandleNotesItem(Request: TWebRequest; Response: TWebResponse; const NoteId: Integer);
  public
  end;

var
  WebModuleClass: TComponentClass = TWebModule1;

implementation

{$R *.dfm}

function TWebModule1.AppFolder: string;
begin
  Result := IncludeTrailingPathDelimiter(ExtractFilePath(GetModuleName(HInstance)));
end;

function TWebModule1.ConfigPath: string;
begin
  Result := AppFolder + 'config.ini';
end;

function TWebModule1.NewConnection: TFDConnection;
var
  Ini: TIniFile;
  Server, Database, UserName, Password: string;
  UseWindowsAuth: Boolean;
  DriverLink: TFDPhysMSSQLDriverLink;
begin
  if not FileExists(ConfigPath) then
    raise Exception.CreateFmt('Config not found: %s (create from config.ini.example)', [ConfigPath]);

  Ini := TIniFile.Create(ConfigPath);
  try
    Server := Ini.ReadString('db', 'server', '.\SQLEXPRESS');
    Database := Ini.ReadString('db', 'database', 'NotesWebApp');
    UseWindowsAuth := Ini.ReadBool('db', 'windows_auth', True);
    UserName := Ini.ReadString('db', 'username', '');
    Password := Ini.ReadString('db', 'password', '');
  finally
    Ini.Free;
  end;

  Result := TFDConnection.Create(nil);
  try
    Result.LoginPrompt := False;
    Result.Params.Clear;
    Result.Params.Values['DriverID'] := 'MSSQL';
    Result.Params.Values['Server'] := Server;
    Result.Params.Values['Database'] := Database;
    Result.Params.Values['MARS'] := 'Yes';

    if UseWindowsAuth then
      Result.Params.Values['OSAuthent'] := 'Yes'
    else
    begin
      Result.Params.Values['OSAuthent'] := 'No';
      Result.Params.Values['User_Name'] := UserName;
      Result.Params.Values['Password'] := Password;
    end;

    DriverLink := TFDPhysMSSQLDriverLink.Create(Result);
    DriverLink.VendorLib := '';

    Result.Connected := True;
  except
    Result.Free;
    raise;
  end;
end;

procedure TWebModule1.SendText(Response: TWebResponse; const Text, ContentType: string; StatusCode: Integer);
begin
  Response.StatusCode := StatusCode;
  Response.ContentType := ContentType;
  Response.Content := Text;
end;

procedure TWebModule1.SendJson(Response: TWebResponse; Obj: TJSONValue; StatusCode: Integer);
begin
  try
    SendText(Response, Obj.ToJSON, 'application/json; charset=utf-8', StatusCode);
  finally
    Obj.Free;
  end;
end;

procedure TWebModule1.SendError(Response: TWebResponse; StatusCode: Integer; const MessageText: string);
var
  O: TJSONObject;
begin
  O := TJSONObject.Create;
  O.AddPair('error', MessageText);
  SendJson(Response, O, StatusCode);
end;

function TWebModule1.NoteToJson(const Q: TFDQuery): TJSONObject;
  function DateTimeFieldToIso(const FieldName: string): TJSONValue;
  var
    F: TField;
  begin
    F := Q.FieldByName(FieldName);
    if F.IsNull then
      Exit(TJSONNull.Create);
    Result := TJSONString.Create(DateToISO8601(F.AsDateTime, True));
  end;
begin
  Result := TJSONObject.Create;
  Result.AddPair('noteId', TJSONNumber.Create(Q.FieldByName('NoteId').AsInteger));
  Result.AddPair('title', Q.FieldByName('Title').AsString);
  Result.AddPair('body', Q.FieldByName('Body').AsString);
  Result.AddPair('createdAt', DateTimeFieldToIso('CreatedAt'));
  Result.AddPair('updatedAt', DateTimeFieldToIso('UpdatedAt'));
end;

function TWebModule1.NotesToJsonArray(const Q: TFDQuery): TJSONArray;
begin
  Result := TJSONArray.Create;
  Q.First;
  while not Q.Eof do
  begin
    Result.AddElement(NoteToJson(Q));
    Q.Next;
  end;
end;

procedure TWebModule1.HandleIndex(Response: TWebResponse);
const
  Html: PChar =
    '<!doctype html>'
    '<html lang="ru"><head><meta charset="utf-8" />'
    '<meta name="viewport" content="width=device-width, initial-scale=1" />'
    '<title>WebNotesIIS</title>'
    '<style>'
    'body{font-family:Segoe UI,Arial,sans-serif;margin:24px;max-width:900px}'
    'textarea,input{width:100%;padding:10px;margin:6px 0;border:1px solid #ccc;border-radius:8px}'
    'button{padding:10px 14px;border:0;border-radius:10px;background:#0b5fff;color:#fff;cursor:pointer}'
    'button.secondary{background:#eee;color:#111}'
    '.row{display:flex;gap:10px;align-items:center}'
    '.note{border:1px solid #e5e5e5;border-radius:12px;padding:12px;margin:10px 0}'
    '.meta{color:#666;font-size:12px}'
    '</style></head><body>'
    '<h2>WebNotesIIS</h2>'
    '<p class="meta">Delphi WebBroker (ISAPI) + IIS + MS SQL Server</p>'
    '<div class="note">'
    '<div><b>Новая заметка</b></div>'
    '<input id="title" placeholder="Заголовок" />'
    '<textarea id="body" rows="4" placeholder="Текст"></textarea>'
    '<div class="row"><button onclick="createNote()">Создать</button>'
    '<button class="secondary" onclick="loadNotes()">Обновить список</button></div>'
    '</div>'
    '<div id="list"></div>'
    '<script>'
    'async function loadNotes(){'
    ' const r=await fetch("api/notes");'
    ' const a=await r.json();'
    ' const el=document.getElementById("list");'
    ' el.innerHTML="";'
    ' a.forEach(n=>{'
    '  const d=document.createElement("div"); d.className="note";'
    '  d.innerHTML=`<div class="row" style="justify-content:space-between">'
    '   + `<div><b>${escapeHtml(n.title)}</b></div>`'
    '   + `<button class="secondary" onclick="delNote(${n.noteId})">Удалить</button>`'
    '   + `</div>`'
    '   + `<div style="white-space:pre-wrap;margin-top:6px">${escapeHtml(n.body)}</div>`'
    '   + `<div class="meta">#${n.noteId} · ${n.createdAt||""}</div>`;'
    '  el.appendChild(d);'
    ' });'
    '}'
    'async function createNote(){'
    ' const title=document.getElementById("title").value||"";'
    ' const body=document.getElementById("body").value||"";'
    ' const r=await fetch("api/notes",{method:"POST",headers:{"Content-Type":"application/json"},body:JSON.stringify({title,body})});'
    ' if(!r.ok){alert("Ошибка создания"); return;}'
    ' document.getElementById("title").value=""; document.getElementById("body").value="";'
    ' await loadNotes();'
    '}'
    'async function delNote(id){'
    ' const r=await fetch(`api/notes/${id}`,{method:"DELETE"});'
    ' if(!r.ok){alert("Ошибка удаления"); return;}'
    ' await loadNotes();'
    '}'
    'function escapeHtml(s){'
    ' return String(s).replace(/[&<>\"'']/g, c => ({"&":"&amp;","<":"&lt;",">":"&gt;","\"":"&quot;","''":"&#39;"}[c]));'
    '}'
    'loadNotes();'
    '</script>'
    '</body></html>';
begin
  SendText(Response, string(Html), 'text/html; charset=utf-8', 200);
end;

procedure TWebModule1.HandleNotesCollection(Request: TWebRequest; Response: TWebResponse);
var
  Conn: TFDConnection;
  Q: TFDQuery;
  BodyJson: TJSONObject;
  V: TJSONValue;
  Title, Body: string;
  NewId: Integer;
begin
  if SameText(Request.Method, 'GET') then
  begin
    Conn := NewConnection;
    try
      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'SELECT NoteId, Title, Body, CreatedAt, UpdatedAt FROM dbo.Notes ORDER BY CreatedAt DESC;';
        Q.Open;
        SendJson(Response, NotesToJsonArray(Q), 200);
      finally
        Q.Free;
      end;
    finally
      Conn.Free;
    end;
    Exit;
  end;

  if SameText(Request.Method, 'POST') then
  begin
    V := TJSONObject.ParseJSONValue(Request.Content);
    if not (V is TJSONObject) then
    begin
      V.Free;
      SendError(Response, 400, 'Invalid JSON body');
      Exit;
    end;
    BodyJson := TJSONObject(V);
    try
      Title := BodyJson.GetValue<string>('title', '');
      Body := BodyJson.GetValue<string>('body', '');
      if Trim(Title) = '' then
      begin
        SendError(Response, 400, 'Title is required');
        Exit;
      end;
    finally
      BodyJson.Free;
    end;

    Conn := NewConnection;
    try
      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'INSERT INTO dbo.Notes (Title, Body) OUTPUT Inserted.NoteId VALUES (:Title, :Body);';
        Q.ParamByName('Title').AsString := Title;
        Q.ParamByName('Body').AsString := Body;
        Q.Open;
        NewId := Q.Fields[0].AsInteger;
      finally
        Q.Free;
      end;

      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'SELECT NoteId, Title, Body, CreatedAt, UpdatedAt FROM dbo.Notes WHERE NoteId = :Id;';
        Q.ParamByName('Id').AsInteger := NewId;
        Q.Open;
        if Q.IsEmpty then
          SendError(Response, 500, 'Failed to read created note')
        else
          SendJson(Response, NoteToJson(Q), 201);
      finally
        Q.Free;
      end;
    finally
      Conn.Free;
    end;
    Exit;
  end;

  SendError(Response, 405, 'Method not allowed');
end;

procedure TWebModule1.HandleNotesItem(Request: TWebRequest; Response: TWebResponse; const NoteId: Integer);
var
  Conn: TFDConnection;
  Q: TFDQuery;
  V: TJSONValue;
  BodyJson: TJSONObject;
  Title, Body: string;
  Affected: Integer;
begin
  if SameText(Request.Method, 'GET') then
  begin
    Conn := NewConnection;
    try
      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'SELECT NoteId, Title, Body, CreatedAt, UpdatedAt FROM dbo.Notes WHERE NoteId = :Id;';
        Q.ParamByName('Id').AsInteger := NoteId;
        Q.Open;
        if Q.IsEmpty then
          SendError(Response, 404, 'Not found')
        else
          SendJson(Response, NoteToJson(Q), 200);
      finally
        Q.Free;
      end;
    finally
      Conn.Free;
    end;
    Exit;
  end;

  if SameText(Request.Method, 'PUT') then
  begin
    V := TJSONObject.ParseJSONValue(Request.Content);
    if not (V is TJSONObject) then
    begin
      V.Free;
      SendError(Response, 400, 'Invalid JSON body');
      Exit;
    end;
    BodyJson := TJSONObject(V);
    try
      Title := BodyJson.GetValue<string>('title', '');
      Body := BodyJson.GetValue<string>('body', '');
      if Trim(Title) = '' then
      begin
        SendError(Response, 400, 'Title is required');
        Exit;
      end;
    finally
      BodyJson.Free;
    end;

    Conn := NewConnection;
    try
      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text :=
          'UPDATE dbo.Notes ' +
          'SET Title = :Title, Body = :Body, UpdatedAt = SYSUTCDATETIME() ' +
          'WHERE NoteId = :Id; ' +
          'SELECT @@ROWCOUNT AS Affected;';
        Q.ParamByName('Title').AsString := Title;
        Q.ParamByName('Body').AsString := Body;
        Q.ParamByName('Id').AsInteger := NoteId;
        Q.Open;
        Affected := Q.FieldByName('Affected').AsInteger;
      finally
        Q.Free;
      end;

      if Affected = 0 then
      begin
        SendError(Response, 404, 'Not found');
        Exit;
      end;

      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'SELECT NoteId, Title, Body, CreatedAt, UpdatedAt FROM dbo.Notes WHERE NoteId = :Id;';
        Q.ParamByName('Id').AsInteger := NoteId;
        Q.Open;
        SendJson(Response, NoteToJson(Q), 200);
      finally
        Q.Free;
      end;
    finally
      Conn.Free;
    end;
    Exit;
  end;

  if SameText(Request.Method, 'DELETE') then
  begin
    Conn := NewConnection;
    try
      Q := TFDQuery.Create(nil);
      try
        Q.Connection := Conn;
        Q.SQL.Text := 'DELETE FROM dbo.Notes WHERE NoteId = :Id; SELECT @@ROWCOUNT AS Affected;';
        Q.ParamByName('Id').AsInteger := NoteId;
        Q.Open;
        Affected := Q.FieldByName('Affected').AsInteger;
      finally
        Q.Free;
      end;

      if Affected = 0 then
        SendError(Response, 404, 'Not found')
      else
        SendJson(Response, TJSONObject.Create.AddPair('deleted', TJSONNumber.Create(NoteId)), 200);
    finally
      Conn.Free;
    end;
    Exit;
  end;

  SendError(Response, 405, 'Method not allowed');
end;

procedure TWebModule1.WebModule1DispatchAction(Sender: TObject; Request: TWebRequest;
  Response: TWebResponse; var Handled: Boolean);
var
  Path: string;
  IdStr: string;
  NoteId: Integer;
begin
  Handled := True;
  try
    Path := Request.PathInfo;
    if Path = '' then
      Path := '/';
    if (Length(Path) > 1) and Path.EndsWith('/') then
      Path := Copy(Path, 1, Length(Path) - 1);

    if SameText(Path, '/') then
    begin
      HandleIndex(Response);
      Exit;
    end;

    if SameText(Path, '/api/notes') then
    begin
      HandleNotesCollection(Request, Response);
      Exit;
    end;

    if StartsText('/api/notes/', Path) then
    begin
      IdStr := Copy(Path, Length('/api/notes/') + 1, MaxInt);
      if not TryStrToInt(IdStr, NoteId) then
      begin
        SendError(Response, 400, 'Invalid note id');
        Exit;
      end;
      HandleNotesItem(Request, Response, NoteId);
      Exit;
    end;

    SendError(Response, 404, 'Not found');
  except
    on E: Exception do
      SendError(Response, 500, E.ClassName + ': ' + E.Message);
  end;
end;

end.

