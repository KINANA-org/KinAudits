





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ExecutionReportsParameters_SelectAll] 
@reportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
SELECT executionReportsParameters.*, parameters.parameterKey from executionReportsParameters
inner join parameters 
On parameters.parameterId = executionReportsParameters.parameterId
WHERE executionReportsParameters.reportInstanceId = @reportInstanceId
END

GO

