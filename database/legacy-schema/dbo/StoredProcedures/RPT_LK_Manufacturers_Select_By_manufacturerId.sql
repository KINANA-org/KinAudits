


CREATE PROCEDURE [dbo].[RPT_LK_Manufacturers_Select_By_manufacturerId] 
@manufacturerId			int
AS
BEGIN

Select [manufacturerId],[manufacturerName],[manufacturerNameEN]
from   [dbo].[manufacturers]
where  [manufacturerId]=@manufacturerId
END

GO

