





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportInstanceParameters_SelectByReportInstanceId]
	@ReportInstanceId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	SELECT TOP(1) * from 
	v_BE_reportInstanceParameters
	WHERE v_BE_reportInstanceParameters.reportInstanceId= @ReportInstanceId
END

GO

