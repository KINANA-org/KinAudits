






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Visit_SelectDetailByID] 
	@visitId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT * FROM visitDetails where visitId=@visitId
END

GO

