






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Region_SelectByCityID]

@cityId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM regions where cityId=@cityId

END

GO

