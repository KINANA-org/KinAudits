





-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ExecutionReportsParameters_Insert] 
	@reportInstanceId bigInt
      ,@parameterId  bigInt
      ,@parameterValue nvarchar(255)
	
	AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    -- Insert statements for procedure here
	Insert Into executionReportsParameters 
	(
	[reportInstanceId]
      ,[parameterId]
      ,[parameterValue]
	  )

	  Values (
	  @reportInstanceId,@parameterId,@parameterValue
	  )
END

GO

