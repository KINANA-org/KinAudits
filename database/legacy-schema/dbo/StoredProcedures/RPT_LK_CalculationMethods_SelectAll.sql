


CREATE PROCEDURE [dbo].[RPT_LK_CalculationMethods_SelectAll]
@questionTypeId		int
AS
BEGIN

if(@questionTypeId=1 Or @questionTypeId=2)
begin
SELECT        calculationMethodId, calculationMethodName, calculationMethodNameEN
FROM            calculationMethods

End



END

GO

