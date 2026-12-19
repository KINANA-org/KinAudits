






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Region_SelectByID]

@regionId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM regions where regionId=@regionId

END

GO

