






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_City_SelectByID]

@cityId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM cities where cityId=@cityId

END

GO

