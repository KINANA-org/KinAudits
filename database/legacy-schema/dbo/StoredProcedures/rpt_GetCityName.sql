


CREATE PROCEDURE [dbo].[rpt_GetCityName]
@cityId			int
AS
BEGIN

SELECT        cityId, cityNameEN, isActive
FROM            cities
WHERE        (isActive = 1) and cityId=@cityId


END

GO

