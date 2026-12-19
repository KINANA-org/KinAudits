




-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE PROCEDURE [dbo].[BE_ReportsQuestion_Insert]
	@questionId bigInt
	,@reportId bigInt
	,@order int
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

   Insert Into reportsQuestions ([reportId],[questionId],[isRequiredQuestion],[questionOrder])
   Values( @reportId,@questionId,1,@order)
END

GO

