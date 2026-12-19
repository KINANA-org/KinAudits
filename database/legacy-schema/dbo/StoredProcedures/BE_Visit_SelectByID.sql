






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Visit_SelectByID] 
	@visitId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT * FROM visits where visitId=@visitId
END

GO

