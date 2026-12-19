






-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
Create PROCEDURE [dbo].[BE_Brand_SelectByManufacturerId] 
	@manufacturerId bigint
AS
BEGIN
	SET NOCOUNT ON;

  
	SELECT * FROM brands where manufacturerId=@manufacturerId
END

GO

