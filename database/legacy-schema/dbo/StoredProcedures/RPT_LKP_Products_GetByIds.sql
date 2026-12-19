

-- =============================================
-- Author:		<Author,,Name>
-- Create date: <Create Date,,>
-- Description:	<Description,,>
-- =============================================
CREATE procedure [dbo].[RPT_LKP_Products_GetByIds]
@productId		varchar(Max),
@headerGroupedBy	int
AS
BEGIN

If(@headerGroupedBy=4)
begin
Select ISNULL(NULLIF(products.productNameEN,''),products.productName) as productname
from products
Where productId in (Select value from rpt_FnSplit(@productId))
End
Else IF(@headerGroupedBy=3)
begin
SELECT   Distinct  brands.brandNameEN AS productname
FROM            products INNER JOIN
                         brands ON products.brandId = brands.brandId
WHERE        (products.productId IN
                             (SELECT        Value
                                FROM            dbo.rpt_FnSplit(@productId)))
End
else IF(@headerGroupedBy=1)
begin
SELECT   Distinct     manufacturers.manufacturerNameEN as productname
FROM            products INNER JOIN
                         brands ON products.brandId = brands.brandId INNER JOIN
                         manufacturers ON brands.manufacturerId = manufacturers.manufacturerId
Where productId in (Select value from rpt_FnSplit(@productId)) 
END

END

GO

