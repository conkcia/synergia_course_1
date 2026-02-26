/*
  MS SQL Server schema for WebNotesIIS (Delphi WebBroker demo)

  Run in SQL Server Management Studio (SSMS).
*/

IF DB_ID(N'NotesWebApp') IS NULL
BEGIN
  CREATE DATABASE NotesWebApp;
END
GO

USE NotesWebApp;
GO

IF OBJECT_ID(N'dbo.Notes', N'U') IS NOT NULL
BEGIN
  DROP TABLE dbo.Notes;
END
GO

CREATE TABLE dbo.Notes
(
  NoteId    INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Notes PRIMARY KEY,
  Title     NVARCHAR(200)     NOT NULL,
  Body      NVARCHAR(MAX)     NOT NULL,
  CreatedAt DATETIME2(0)      NOT NULL CONSTRAINT DF_Notes_CreatedAt DEFAULT (SYSUTCDATETIME()),
  UpdatedAt DATETIME2(0)      NULL
);
GO

CREATE INDEX IX_Notes_CreatedAt ON dbo.Notes (CreatedAt DESC);
GO

