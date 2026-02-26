library WebNotesIIS;

uses
  System.SysUtils,
  System.Classes,
  Web.WebReq,
  Web.WebBroker,
  Web.HTTPApp,
  WebModuleUnit1 in 'WebModuleUnit1.pas' {WebModule1: TWebModule};

exports
  GetExtensionVersion,
  HttpExtensionProc,
  TerminateExtension;

begin
  Application.Initialize;
  Application.WebModuleClass := WebModuleClass;
  Application.Run;
end.

