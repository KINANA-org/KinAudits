



CREATE PROCEDURE [dbo].[RPT_LK_City_NameEN_ById]
@cityId			int
AS
BEGIN

SELECT        cityId,cityName ,cityNameEN
FROM            cities
WHERE        (isActive = 1) and cityId=@cityId


END

GO

