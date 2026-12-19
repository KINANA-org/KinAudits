

Create view [dbo].[BE_ReportRunningParameters] as
SELECT ERP.* ,p.parameterNameEN from executionReportsParameters as ERP
inner join parameters as P
On P.parameterId = ERP.parameterId

GO

