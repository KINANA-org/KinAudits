



CREATE PROCEDURE [dbo].[RPT_Manufacturers_GetByIds]
@manufacturerId		Varchar(Max)
AS
BEGIN
Select 
manufacturerId,
ISNULL(NullIF(CAST(manufacturerNameEn as nvarchar),''),manufacturerName) as manufacturerName,
manufacturerNameEN
from manufacturers
Where manufacturerId in (select value from rpt_FnSplit(@manufacturerId))
END

GO

