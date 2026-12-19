
-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[SelectVisitDetailByID] 
	@visitId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT * FROM visitDetails where visitId=@visitId
END

GO

