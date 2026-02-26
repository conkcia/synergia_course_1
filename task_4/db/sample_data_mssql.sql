USE NotesWebApp;
GO

INSERT INTO dbo.Notes (Title, Body)
VALUES
  (N'Первая заметка', N'Пример данных для демонстрации работы WEB‑приложения.'),
  (N'Полезная информация', N'Система: Delphi WebBroker (ISAPI) + IIS + MS SQL Server.'),
  (N'План на неделю', N'1) Настроить IIS. 2) Подключить БД. 3) Протестировать API.');
GO

