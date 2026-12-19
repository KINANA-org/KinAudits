






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Manufacturer_SelectByID]

@manufacturerId bigint

AS
BEGIN
	SET NOCOUNT ON;
	
	SELECT * FROM manufacturers where manufacturerId=@manufacturerId

END

GO

