





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_Parameters_SelectByTemplate]
	-- Add the parameters for the stored procedure here
	@reportTemplateId bigInt
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here

	SELECT DISTINCT parameters.* from parameters 
	Inner JOIN parametersTemplates 
	On parametersTemplates.parameterId = parameters.parameterId
	WHERE parametersTemplates.reportTemplateId = @reportTemplateId

END

GO

